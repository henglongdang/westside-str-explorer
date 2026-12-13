# Westside STR Explorer

An interactive look at short-term rentals in the neighborhoods around UCLA,
built in R Shiny. It maps and analyzes 5,207 Airbnb listings across 17
Westside neighborhoods: where they cluster, what they charge, who runs them
and how prices change with distance from campus.

- **App:** <https://westsidestr.shinyapps.io/westside-str-explorer/>
- **Documentation:** <https://henglongdang.github.io/westside-str-explorer/>
  ([user guide](docs/USER_GUIDE.md), [specification](docs/SPECIFICATION.md),
  [methodology](docs/METHODOLOGY.md), [data dictionary](docs/DATA_DICTIONARY.md),
  [deployment](docs/DEPLOYMENT.md))

![Overview page](docs/img/overview.png)

## Why this project exists

Westwood, Sawtelle, Palms, Brentwood and Santa Monica have some of the tightest
rental markets in Los Angeles. Tens of thousands of students, university staff
and long-time residents compete for the same apartments, and every whole unit
listed on a short-term rental platform year-round is one fewer home for them.

**Westside STR Explorer** maps every active Airbnb listing across 17 Westside
neighborhoods and asks four questions:

1. **Where** are listings concentrated, and do a few neighborhoods carry most of them?
2. **What** drives nightly prices: room type, guest capacity, neighborhood or distance from campus?
3. **Who** operates these listings: individual residents or commercial hosts?
4. **For someone who needs a short stay near campus**, what is a fair price, and where is the best value?

Anyone can explore these questions without code, and every number traces back
to a documented, reproducible pipeline.

## Headline findings

All figures are from the September 2026 snapshot, with no filters applied. The app recomputes every one of them for whatever you filter.

| | |
|---|---|
| **5,207** listings across 17 neighborhoods | **78%** are entire homes or apartments |
| **$261** median nightly price | **68%** belong to hosts with more than one listing |
| **54%** are entire homes open 180+ days a year | **19%** belong to operators with 21+ LA listings |
| **50%** require a 30+ night minimum stay | Host concentration (Gini) of **0.43** |

* Prices *rise* with distance from campus overall (Spearman ρ ≈ 0.22). The
  coastal neighborhoods (Santa Monica, Venice) are pricier than the
  student-heavy core next to campus.
* Listings within 3 km of UCLA have a median of about **$137** a night, roughly
  $140 less than listings farther out. Many are private rooms and monthly
  rentals aimed at students and visiting staff.
* Holding room type, neighborhood and distance fixed, each extra guest a
  listing sleeps adds about **21%** to its nightly price.

## Features

| Page | What it does |
|---|---|
| **Overview** | Opening statement with a dot map of every listing, six live headline figures, auto-written findings, listings by neighborhood, price-by-distance curves and a host-size breakdown. |
| **Map** | Every listing on an interactive map. Color by price, room type, distance band, rating or host size; switch between points, clusters and a heatmap; neighborhood boundaries, 1/3/5/10 km rings around UCLA, four basemaps, and rich popups with a link to each listing. A live panel summarizes the listings in view. |
| **Neighborhoods** | Choropleth and ranking for 10 selectable measures, room-type mix, price, availability and distance box plots, and a sortable comparison table. |
| **Prices** | Price distributions (log or linear), price vs. guests and vs. distance, a regression coefficient plot with 95% CIs (log or dollar scale), Pearson/Spearman correlation and Kruskal-Wallis tests, and a plain-English summary. |
| **Market & hosts** | Housing-impact indicators: year-round whole-home rentals, commercial operators, Lorenz curve and Gini of host concentration, top operators, minimum-stay mix, City of LA registration status, and estimated revenue. |
| **Estimator** | Describe a place, drop a pin on a mini-map and get a model-based price with an 80% prediction interval, a check of any asking price, and the most comparable nearby listings. |
| **Finder** | Budget, guests, commute limit (walk or bike minutes), stay length, rating and must-haves in; a ranked shortlist and numbered map out. Ranking weights are adjustable. |
| **About** | How-to guide, glossary, data pipeline illustration, methods, limitations, full data dictionary, and CSV downloads. |

<table>
  <tr>
    <td><img src="docs/img/map.png" alt="Map page"></td>
    <td><img src="docs/img/neighborhoods.png" alt="Neighborhoods page"></td>
  </tr>
  <tr>
    <td><img src="docs/img/estimator.png" alt="Estimator page"></td>
    <td><img src="docs/img/market.png" alt="Market and hosts page"></td>
  </tr>
</table>

## Live app and documentation

- App: <https://westsidestr.shinyapps.io/westside-str-explorer/> (hosted on shinyapps.io)
- Documentation site: <https://henglongdang.github.io/westside-str-explorer/> (built from `docs/` by GitHub Pages)

## Run it locally

Requirements: R 4.3 or newer.

```r
install.packages(c("shiny", "bslib", "leaflet", "leaflet.extras",
                   "plotly", "DT", "sf", "jsonlite"))

# from the project root
shiny::runApp("app")
```

The prepared data ships in `app/data/`, so the app runs immediately. To rebuild
it from the raw snapshot, run `Rscript data-raw/prepare_data.R`.

## Project structure

```
westside-str-explorer/
├── app/                         Deployable Shiny application
│   ├── app.R                    UI layout and server wiring
│   ├── R/                       Auto-sourced modules and helpers
│   │   ├── config.R             Constants: UCLA location, neighborhoods, palette
│   │   ├── utils.R              Haversine distance, travel time, formatting
│   │   ├── theme.R              bslib theme, plotly/leaflet/DT helpers
│   │   ├── data.R               Data loading and the data dictionary
│   │   ├── ui_components.R      Headline figures, notes, opening, footer
│   │   ├── mod_filters.R        Global sidebar filters
│   │   ├── mod_overview.R       Overview page
│   │   ├── mod_map.R            Map page
│   │   ├── mod_neighborhoods.R Neighborhood comparison page
│   │   ├── mod_prices.R         Price analysis and statistical tests
│   │   ├── mod_market.R         Hosts and housing-market indicators
│   │   ├── mod_estimator.R      Price estimator
│   │   ├── mod_finder.R         Rental finder
│   │   └── mod_about.R          Guide, methods and about pages
│   ├── data/                    Prepared data read at startup
│   └── www/                     CSS, logo and illustrations
├── data-raw/                    Raw snapshot and the cleaning pipeline
│   ├── listings.csv.gz
│   ├── neighbourhoods.geojson
│   └── prepare_data.R
├── docs/                        Documentation and screenshots
├── deploy/deploy.R              One-command shinyapps.io deployment
├── tests/                       testthat unit and data-contract tests
├── LICENSE
└── README.md
```

## Testing

```bash
Rscript tests/run_tests.R
```

There are 42 checks. They cover the distance and travel-time helpers, the
formatters, the value score, the Gini coefficient, the cleaned-data contract
(unique IDs, valid ranges, distances that agree with coordinates), and model
fitting.

## Data and credit

Listing and boundary data: [Inside Airbnb](https://insideairbnb.com), Los
Angeles, snapshot of September 14, 2026, licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Basemaps © Esri and
OpenStreetMap contributors. This project is independent and is not affiliated
with Airbnb, Inside Airbnb or UCLA.

## License

© 2026 **Henglong Dang**. All rights reserved. The code, design and
documentation may be viewed but not copied, modified or redistributed without
written permission. See [LICENSE](LICENSE).
