# Product & Technical Specification

**Product:** Westside STR Explorer
**Version:** 2.1.0
**Author:** Henglong Dang
**Status:** Released (deployment-ready)

---

## 1. Purpose and scope

Westside STR Explorer is a browser-based, read-only analytical application
about short-term rentals (STRs) listed on Airbnb in 17 neighborhoods of the
Los Angeles Westside around UCLA. It turns one public data snapshot into
interactive maps, comparisons, statistical analysis and two decision tools (a
price estimator and a rental finder).

**In scope:** exploring, comparing, modeling and downloading listing data for
the study area; explaining methods and limitations.

**Out of scope:** bookings or transactions; user accounts; data from other
platforms; live or real-time data; legal determinations about individual
listings.

## 2. Users and goals

| Persona | Primary goal | Key pages |
|---|---|---|
| Student / visiting scholar | Find a fairly priced short stay within an easy commute of campus | Finder, Estimator, Map |
| Resident / housing advocate | See where whole-home, year-round and commercial STRs concentrate | Market & hosts, Neighborhoods, Map |
| Host | Benchmark a nightly rate against comparable listings | Estimator, Prices |
| Analyst / learner | Inspect methods, tests and data; download the data | Prices, Data & methods |

## 3. Functional requirements

### 3.1 Global

| ID | Requirement |
|---|---|
| G-1 | A persistent navigation bar gives access to Overview, Map, Neighborhoods, Prices, Market & hosts, Estimator, Finder, and an About menu (How to use, Data & methods, About the project). |
| G-2 | A global filter sidebar holds study area, neighborhoods, room type, price range, minimum guests, maximum distance, stay type, minimum rating, an include-unrated toggle, and a Superhost toggle. |
| G-3 | Filters apply to Overview, Map, Neighborhoods, Prices, and Market & hosts. The sidebar collapses automatically on pages that do not use it. |
| G-4 | A live counter shows matching listings out of the total. |
| G-5 | *Reset filters* restores all defaults. |
| G-6 | Filter changes are debounced (250 ms) before recomputation. |
| G-7 | Every output fails gracefully when filters match nothing or too few rows, with an explanatory message instead of an error. |
| G-8 | Every page shows a footer with version, data source and license, and every card that needs one has an ⓘ tooltip. |

### 3.2 Overview

| ID | Requirement |
|---|---|
| O-1 | Opening section: a one-sentence finding, a short narrative, buttons to Map, Finder and How to use, and a static dot map of every listing in the current selection. |
| O-2 | A row of six headline figures: listings, median price, % entire homes, % from multi-listing hosts, median distance to UCLA, % with a 30+ night minimum. |
| O-3 | Five auto-generated insight sentences computed from the filtered data. |
| O-4 | Charts: listings by neighborhood stacked by room type; median price by distance band and room type (bands with fewer than 3 listings suppressed); host-size bar chart. |

### 3.3 Map

| ID | Requirement |
|---|---|
| M-1 | Plot each filtered listing at its coordinates on a canvas-rendered leaflet map centered on UCLA. |
| M-2 | Color by price (7 bins), room type, distance band, rating (5 bins plus gray for unrated) or host size, with a matching legend. |
| M-3 | Display modes: points, clusters, heatmap. Point size is adjustable and can optionally scale with guests. |
| M-4 | Overlays: neighborhood polygons (core neighborhoods emphasized), distance rings at 1/3/5/10 km, a UCLA marker. Each overlay can be toggled. |
| M-5 | Basemaps: Light, Streets, Satellite, Dark. None requires an API key. |
| M-6 | Popup per listing with title, price, type, size, rating, minimum stay, availability, distance with walk and bike times, host info, and an external link. |
| M-7 | A live summary of listings within the current map bounds. |
| M-8 | A *Zoom to filtered listings* action. |

### 3.4 Neighborhoods

| ID | Requirement |
|---|---|
| N-1 | Ten selectable measures drive a choropleth and a ranking bar chart together. |
| N-2 | Neighborhoods with fewer than 10 listings are visually de-emphasized. |
| N-3 | Room-type mix (100% stacked), and box plots of price (log), availability and distance. |
| N-4 | A sortable, searchable comparison table with all measures. |

### 3.5 Prices

| ID | Requirement |
|---|---|
| P-1 | Histogram of price by room type with a log/linear toggle. |
| P-2 | Scatter of price vs. guests with a linear trend; scatter of price vs. distance with LOWESS trends per region. |
| P-3 | OLS model of log(price) or price on guests, distance, room type and neighborhood, fitted on the filtered data (n ≥ 20). Single-level factors are dropped automatically. |
| P-4 | Coefficient plot with 95% CIs, color-coded by significance. Log coefficients are shown as % effects. |
| P-5 | Pearson and Spearman correlation (price vs. distance) and Kruskal-Wallis tests (price by room type and by neighborhood), each with a verdict. |
| P-6 | A plain-English summary and the raw R output in a collapsible panel. |

### 3.6 Market & hosts

| ID | Requirement |
|---|---|
| H-1 | KPIs: count and share of entire homes with availability ≥ 180 days; share from 21+ listing operators; Gini of listings per host; share of City of LA short-stay listings that display a registration number. |
| H-2 | Lorenz curve annotated with the share held by the top 10% of hosts. |
| H-3 | Top 15 operators, anonymised, stacked by room type. |
| H-4 | Minimum-stay distribution, split into short-stay and monthly-plus. |
| H-5 | Registration status by neighborhood (City of LA only). |
| H-6 | Estimated revenue by room type (log scale); year-round whole-home rentals by neighborhood. |

### 3.7 Estimator

| ID | Requirement |
|---|---|
| E-1 | Inputs: room type, stay type, guests, bedrooms, bathrooms, shared bath, optional asking price, and a location pin set by clicking a mini-map. |
| E-2 | Point-in-polygon lookup assigns the neighborhood. A pin outside the study area produces a warning and no estimate. |
| E-3 | Output: back-transformed point estimate and 80% prediction interval from a log-price OLS fitted once at startup on all complete listings. |
| E-4 | Comparables: up to 15 nearest listings with the same room type and stay type, guests within ±1, and (for entire homes) bedrooms within ±1. |
| E-5 | Verdict on the asking price relative to the interval, with the % difference from the estimate. |
| E-6 | A histogram placing the estimate, interval and asking price within the price distribution for the same room type and stay type. |

### 3.8 Finder

| ID | Requirement |
|---|---|
| F-1 | Inputs: budget, guests, room types, commute limit (walk/bike 15/30 min or any), stay length, minimum rating, include-unrated, instant book, private bath, three ranking weights. |
| F-2 | Hard filters are applied first, then a weighted score from 0 to 100 (normalized weights). |
| F-3 | Output: four headline figures, a numbered map of the top 25, and a ranked table of up to 200 rows with external links. |
| F-4 | Selecting a table row flies the map to that listing and opens a popup. |

### 3.9 About

| ID | Requirement |
|---|---|
| A-1 | How-to guide, audience notes, tips and glossary. |
| A-2 | Pipeline illustration, cleaning steps with live row counts from `metadata.json`, methods, limitations. |
| A-3 | Searchable data dictionary; CSV download of the filtered data and of the dictionary. |
| A-4 | Author, credits, data license, and project license. |

## 4. Non-functional requirements

| Area | Requirement |
|---|---|
| Performance | Cold start under 10 s on a shinyapps.io free instance: data loads once per R process and the estimator model is fitted once. Filter-to-render under 1 s for the full dataset: canvas markers, `scattergl` scatters, debounced inputs. |
| Footprint | Prepared data under 2 MB on disk; the deployment bundle contains only `app/`. |
| Compatibility | Current Chrome, Edge, Firefox and Safari. Layout adapts down to tablet width; the sidebar collapses on mobile. |
| Accessibility | Semantic headings; alt text on images; color palettes that stay distinguishable for common color-vision deficiencies (slate blue, sage, sand and violet, with a single-hue sequential ramp); tooltips that repeat key definitions in text; WCAG AA contrast for body text. |
| Security & privacy | Read-only. No user data is stored. No host names, photos or free-text descriptions are loaded. Listing HTML is escaped before insertion into popups and tables. No secrets in the repository. |
| Reliability | Every reactive output validates its inputs. Proxy map updates wait until the map has rendered. |
| Maintainability | One module per page, pure helper functions in `utils.R`, constants in `config.R`, automated tests in `tests/`. |
| Reproducibility | `data-raw/prepare_data.R` deterministically rebuilds `app/data/` from the raw snapshot and records counts and trimming limits in `metadata.json`. |

## 5. Architecture

```mermaid
flowchart LR
  subgraph Offline["Offline (data-raw/)"]
    RAW[listings.csv.gz<br/>neighbourhoods.geojson] --> PREP[prepare_data.R]
  end
  PREP --> DATA[(app/data/<br/>listings_clean.csv<br/>westside_neighborhoods.geojson<br/>metadata.json)]

  subgraph App["Shiny app (app/)"]
    DATA --> LOAD[data.R<br/>load once per process]
    LOAD --> EST[fit_estimator]
    LOAD --> FILT[mod_filters<br/>filtered reactive]
    FILT --> OV[mod_overview]
    FILT --> MAP[mod_map]
    FILT --> NB[mod_neighborhoods]
    FILT --> PR[mod_prices]
    FILT --> MK[mod_market]
    FILT --> ME[mod_about: downloads]
    LOAD --> FI[mod_finder]
    EST --> ES[mod_estimator]
    LOAD --> ES
  end
```

### 5.1 Reactive design

* `filters_server()` returns one debounced reactive, `filtered()`. Every
  filter-driven module receives it as its `data` argument; no module reads the
  sidebar inputs directly.
* The Estimator and Finder are self-contained. They read the full `listings`
  table and their own inputs.
* Leaflet maps render once. All later changes go through `leafletProxy()`.
  `map_ready()` holds back the first proxy update until the map reports its
  bounds, which avoids lost updates on tabs that were hidden when the session
  started.

### 5.2 Module contract

Each page module exposes `*_ui(id, ...)` and `*_server(id, ...)` and uses
`shiny::NS(id)` for every input and output ID. Shared building blocks
(`kpi_box`, `card_title`, `callout`, `page_intro`, `style_plotly`,
`dt_table`, `add_basemaps`) keep the visual language consistent.

### 5.3 Technology

| Layer | Choice | Reason |
|---|---|---|
| Framework | Shiny 1.14 + bslib 0.12 (Bootstrap 5) | Modern layout primitives (navbar, sidebar, cards), theming |
| Maps | leaflet 2.2, leaflet.extras | Canvas markers, clustering, heatmap, proxies |
| Charts | plotly 4.12 | Interactive hover, zoom and legend toggling; WebGL scatter |
| Tables | DT 0.34 | Sorting, search, formatting |
| Spatial | sf 1.1 | GeoJSON I/O, point-in-polygon |
| Typeface | Public Sans (one family, tabular figures) | Neutral, highly legible, good numerals |
| Hosting | shinyapps.io | Managed R hosting |

## 6. Data contract

See [DATA_DICTIONARY.md](DATA_DICTIONARY.md) for every field. The app relies
on these invariants, which `tests/testthat/test-data.R` enforces:

* `id` is unique, all digits, and appears in `listing_url`.
* `neighborhood` ∈ the 17 configured names; `region` ∈ {Core (UCLA-adjacent), Greater Westside}.
* `price > 0`, within the recorded trim limits; `accommodates > 0`.
* `0 ≤ availability_365 ≤ 365`; `review_scores_rating` is NA or in [0, 5].
* `dist_ucla_km` equals the haversine distance from the coordinates to UCLA (tolerance 0.001 km).
* `metadata.json$rows_final` equals the row count.

## 7. Visual design system

The interface is meant to read like a carefully edited data report: one
typeface, one accent color, flat panels and hairline rules. Color is
reserved for data.

| Token | Value | Use |
|---|---|---|
| ink | `#1C2321` | Text, active navigation, UCLA marker |
| muted | `#5E6763` | Secondary text, axis labels |
| paper | `#F2F3F1` | Page background |
| card | `#FFFFFF` | Panels, navbar, sidebar |
| line | `#DCDFDB` | Panel borders and rules |
| accent (slate blue) | `#2E4A62` | Primary buttons, entire homes, core neighborhoods |
| accent2 (sage) | `#7C9A86` | Private rooms |
| accent3 (sand) | `#C8B58A` | Hotel rooms, caution notes |
| accent4 (gray) | `#A3ADA8` | Greater Westside, not-significant results |
| accent5 (violet) | `#8E7BA6` | Shared rooms |
| sequential ramp | `#E6DFC9` to `#1B2D3D` (7 steps) | Price, distance and rating on maps and choropleths |

* **Type.** Public Sans throughout, with tabular lining figures so numbers
  align. Page titles 26 px/650, panel titles 16 px/600, body 15 px, notes
  12-13 px. Sentence case everywhere; no all-caps labels.
* **Panels.** White, 1 px `line` border, 6 px radius, no shadows. Each panel
  title has a one-line description underneath saying how to read the chart.
* **Headline figures.** A single bordered strip divided by hairlines: large
  number, plain-language label beneath (for example "78%" / "are entire
  homes").
* **Notes.** A 2 px rule on the left; slate for findings, sand for cautions.
* **Navigation.** Text-only tabs on a white bar; the active tab is underlined
  in ink.
* **Maps.** Esri light-gray basemap, listings as small slate or ramp-colored
  dots with a faint dark outline, UCLA as a white dot ringed in ink.
* **Charts.** No plotly toolbar, light gridlines, no zero lines, ink hover
  labels.
* **Motion.** None beyond hover color changes; `prefers-reduced-motion` is
  respected.

## 8. Acceptance criteria (verified for v2.1.0)

- [x] All ten pages render with no output errors on the full dataset (automated headless-browser check).
- [x] Study-area switch to *Core 5* updates the counter to 2,006 listings.
- [x] Map draws listings, legend, rings and boundaries on first visit; heatmap and cluster modes work.
- [x] Estimator returns an estimate, an interval, comparables and a verdict for a pin in Westwood.
- [x] Finder shows 25 numbered pins and a ranked table with default criteria.
- [x] 42 automated tests pass (`Rscript tests/run_tests.R`).
- [x] All dependencies resolve from CRAN for shinyapps.io deployment.

## 9. Future work

* Add more snapshots to show trends over time (seasonality, move-in week, graduation).
* Overlay rent and vacancy data from public sources to estimate housing impact more directly.
* Optional routing API for true walk, bike and transit times.
* A shareable URL that encodes the filter state (bookmarking).
* A Spanish-language interface.
