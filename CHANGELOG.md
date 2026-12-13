# Changelog

## 2.1.0 (December 2026)

A visual redesign. No changes to the data or the analysis.

### Changed
- One typeface (Public Sans) with tabular figures, replacing the serif and monospace mix.
- A restrained palette: slate blue as the only accent, sage, sand and violet for room types, and a single-hue sequential ramp for maps.
- Flat white panels with hairline borders instead of shadowed cards; every chart has a one-line note on how to read it.
- Headline numbers shown as one divided strip with plain-language labels instead of icon tiles.
- The overview opens with a one-sentence finding beside a dot map of every listing, replacing the illustration.
- Text-only navigation with an underlined active tab; a simpler logo.
- The host-size donut is now a bar chart; the guide's quick start is a plain numbered list.
- Map popups rewritten as sentences; UCLA is drawn the same way on every map; quieter sliders, tables and pagination.
- Pipeline diagram redrawn to match.

### Removed
- The overview illustration and the decorative icons in navigation, filters and buttons.


## 2.0.0 (December 2026)

A rebuild of the project as a standalone, documented application.

### Added
- **Study area** expanded from 5 to 17 Westside neighborhoods, with a *Core 5* switch.
- **Overview** page: hero, six KPI tiles, auto-written insights, three charts.
- **Market & hosts** page: year-round whole-home rentals, commercial operators, Lorenz curve and Gini, top operators, minimum-stay mix, registration status, revenue.
- **Estimator** page: regression-based price estimate with an 80% interval, a pin-drop location, an asking-price verdict, and comparable listings.
- **Finder** page: criteria-based search with commute limits, a weighted ranking, and a numbered map.
- **Map**: clusters and heatmap modes, five color schemes, neighborhood boundaries, distance rings, four key-free basemaps, richer popups with listing links, an in-view summary.
- **Neighborhoods**: choropleth and ranking for 10 measures, box plots, a sortable comparison table.
- **Prices**: log/linear histogram, LOWESS distance trends, Spearman correlation, coefficient plot with CIs, plain-English summary.
- **About**: user guide, glossary, pipeline illustration, methods, limitations, data dictionary, CSV downloads.
- More fields kept from the raw data: bedrooms, bathrooms, reviews and ratings, Superhost status, minimum nights, registration, estimated occupancy and revenue.
- Derived walk and bike times, distance bands, host size, stay type.
- Custom bslib theme, logo, hero illustration and pipeline diagram.
- testthat suite (42 checks), a one-command shinyapps.io deployment script, full documentation.

### Changed
- One UCLA reference point (34.0689, −118.4452) is used everywhere.
- Listing IDs are kept as text, fixing rounding of 18–19 digit IDs.
- Code is split into one module per page with shared helpers.
- The Prices-page regression now uses log(price) and reports % effects.

## 1.0.0

- First version: a listing map, neighborhood summaries, price tests and key findings for five neighborhoods.
