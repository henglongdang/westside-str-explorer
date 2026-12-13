# =============================================================================
#  mod_about.R: user guide, data & methods, and about pages
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

guide_step <- function(n, icon, title, ...) {
  shiny::tags$li(class = "step",
    shiny::h3(class = "step-title", title),
    shiny::p(...))
}

guide_ui <- function(id) {
  shiny::tagList(
    page_intro("How to use the explorer",
               "A two-minute tour. Everything is interactive: hover for details, click legend entries to hide a series, and expand any chart to full screen from its bottom-right corner."),
    bslib::layout_columns(
      col_widths = c(7, 5), fill = FALSE,
      bslib::card(
        card_title("Quick start"),
        shiny::tags$ol(class = "steps",
        guide_step(1, "funnel", "Set the sidebar filters",
          "The left sidebar controls which listings feed the Overview, Map, Neighborhoods, Prices and Market pages. Narrow by study area, neighborhood, room type and price, or open ",
          shiny::em("More filters"), " for guest count, distance to campus, minimum stay, rating and Superhost status. The counter at the top shows how many listings match."),
        guide_step(2, "map", "Explore the map",
          "Color points by price, room type, distance, rating or host size. Switch to Clusters for an uncluttered view or Heatmap to see density. The layer button toggles basemaps, neighborhood boundaries and the 1/3/5/10 km rings around UCLA. Click a point for details and a link to the listing."),
        guide_step(3, "columns-gap", "Compare neighborhoods",
          "Choose a measure (median price, share of entire homes, multi-listing hosts and more) to color the choropleth and rank the bars. The table below holds every measure at once."),
        guide_step(4, "graph-up", "Understand prices",
          "The Prices page shows distributions and runs correlation, Kruskal-Wallis and regression models on whatever you have filtered, with a plain-English summary."),
        guide_step(5, "calculator", "Estimate or check a price",
          "On the Estimator page, describe a place, click the mini-map to drop a pin, and optionally type an asking price. You get a model estimate, an 80% range, comparable nearby listings and a verdict."),
        guide_step(6, "search", "Find a rental",
          "The Finder takes a budget, guest count, commute limit and must-haves, then ranks matches by a weighted score of value, proximity and rating. Adjust the weights to change the ranking."),
        guide_step(7, "download", "Take the data with you",
          "Data & Methods has the full data dictionary and a download button for your current filtered selection as CSV."))
      ),
      shiny::div(
        bslib::card(
          card_title("Who this is for"),
          shiny::tags$ul(class = "plain-list",
            shiny::tags$li(shiny::strong("Students and visiting scholars", .noWS = "after"), ": find short stays near campus and judge whether a price is fair."),
            shiny::tags$li(shiny::strong("Residents and housing advocates", .noWS = "after"), ": see where whole-home, year-round rentals and commercial operators are concentrated."),
            shiny::tags$li(shiny::strong("Hosts", .noWS = "after"), ": benchmark a nightly rate against comparable listings."),
            shiny::tags$li(shiny::strong("Analysts and students of data science", .noWS = "after"), ": a worked example of cleaning, mapping and modeling real listing data in R Shiny."))
        ),
        bslib::card(
          card_title("Tips"),
          shiny::tags$ul(class = "plain-list",
            shiny::tags$li("Each chart has a one-line note under its title saying how to read it."),
            shiny::tags$li("Click a legend entry in any chart to hide that series; double-click to isolate it."),
            shiny::tags$li("Drag across a chart to zoom; double-click to reset."),
            shiny::tags$li("Pages update together: filter to ", shiny::em("Core 5 around campus"), " and every chart follows."),
            shiny::tags$li("Use ", shiny::em("Reset filters"), " to get back to all listings."))
        ),
        bslib::card(
          card_title("Glossary"),
          shiny::tags$dl(class = "glossary",
            shiny::tags$dt("STR"), shiny::tags$dd("Short-term rental, usually a stay under 30 nights."),
            shiny::tags$dt("Core neighborhoods"), shiny::tags$dd("Westwood, Brentwood, Sawtelle, Palms and Santa Monica."),
            shiny::tags$dt("Availability"), shiny::tags$dd("Nights open on the host's calendar, not nights booked."),
            shiny::tags$dt("Multi-listing host"), shiny::tags$dd("A host with two or more listings in Los Angeles."),
            shiny::tags$dt("Prediction interval"), shiny::tags$dd("The range that should contain about 80% of comparable listings' prices."))
        )
      )
    )
  )
}

methods_ui <- function(id, meta) {
  ns <- shiny::NS(id)
  shiny::tagList(
    page_intro("Data and methods",
               "Where the data comes from, how it was cleaned, and how each number in the app is calculated."),
    bslib::card(
      card_title("Data pipeline"),
      shiny::img(src = "img/pipeline.svg", class = "pipeline-img",
                 alt = "Pipeline: raw snapshot, study area, complete rows, trimmed prices, derived fields"),
      shiny::p(class = "small text-muted mt-2",
               sprintf("Source: %s, snapshot of %s. Prepared with data-raw/prepare_data.R.", meta$source, fmt_date_us(meta$snapshot_date)))
    ),
    bslib::layout_columns(
      col_widths = c(6, 6), fill = FALSE,
      bslib::card(
        card_title("Cleaning steps"),
        shiny::tags$ol(
          shiny::tags$li(sprintf("Import Inside Airbnb's Los Angeles detailed listings (%s listings, 90 fields).", fmt_num(meta$rows_raw))),
          shiny::tags$li("Keep 32 analysis fields. Host names, photos and free-text descriptions are left out."),
          shiny::tags$li(sprintf("Restrict to 17 Westside neighborhoods (%s listings).", fmt_num(meta$rows_study_area))),
          shiny::tags$li("Convert price text such as \"$1,250.00\" to numbers, and parse bathrooms, dates and true/false flags."),
          shiny::tags$li(sprintf("Drop listings missing price, location, room type, capacity, availability or host data, plus impossible values and duplicates (%s left).", fmt_num(meta$rows_after_na))),
          shiny::tags$li(sprintf("Trim the cheapest and most expensive 1%% (keep %s to %s a night), leaving %s listings.",
                                 fmt_dollar(meta$price_trim_low), fmt_dollar(meta$price_trim_high), fmt_num(meta$rows_final))),
          shiny::tags$li("Add distance to UCLA (haversine), travel-time estimates, distance band, host size, stay type and registration status.")
        )
      ),
      bslib::card(
        card_title("Methods"),
        shiny::tags$dl(class = "glossary",
          shiny::tags$dt("Distance"), shiny::tags$dd(sprintf("Great-circle (haversine) distance from each listing to central UCLA (%.4f, %.4f), Earth radius 6,371 km.", UCLA_LAT, UCLA_LON)),
          shiny::tags$dt("Travel time"), shiny::tags$dd("Straight-line distance x 1.3 detour factor, at 5 km/h walking and 15 km/h cycling. Planning estimates only."),
          shiny::tags$dt("Correlation"), shiny::tags$dd("Pearson and Spearman correlation between price and distance (cor.test)."),
          shiny::tags$dt("Group differences"), shiny::tags$dd("Kruskal-Wallis rank-sum tests of price across room types and neighborhoods. These are robust to the skew in prices."),
          shiny::tags$dt("Regression"), shiny::tags$dd("OLS of log(price) (or price) on guests, distance, room type and neighborhood. Coefficients are shown as % effects with 95% CIs."),
          shiny::tags$dt("Estimator"), shiny::tags$dd("OLS of log(price) on room type, neighborhood, guests, bedrooms, bathrooms, shared bath, distance and whether a 30+ night minimum applies, fitted once on all complete listings. The 80% prediction interval is back-transformed."),
          shiny::tags$dt("Concentration"), shiny::tags$dd("Lorenz curve and Gini coefficient of listings per host within the filtered set."),
          shiny::tags$dt("Finder score"), shiny::tags$dd("Weighted mix of price-per-guest rank within room type, proximity (linear to 0 at 15 km) and rating (3.5 to 5 scaled to 0-1; unrated = 0.5).")
        )
      )
    ),
    bslib::card(
      card_title("Limitations"),
      shiny::tags$ul(class = "plain-list",
        shiny::tags$li("One snapshot in time. Prices and availability change with the season and with events such as graduation and move-in week."),
        shiny::tags$li("Prices are advertised nightly rates without cleaning fees or taxes, and can differ from what guests actually pay."),
        shiny::tags$li("Airbnb shifts coordinates by up to about 150 m for privacy, so individual points are approximate."),
        shiny::tags$li("Only Airbnb is covered. Vrbo, direct bookings and informal sublets are not in the data."),
        shiny::tags$li("Occupancy and revenue are Inside Airbnb's model-based estimates, not reported figures."),
        shiny::tags$li("Santa Monica, Beverly Hills and Culver City have their own short-term rental rules, which differ from the City of Los Angeles."))
    ),
    bslib::card(
      bslib::card_header(
        class = "d-flex justify-content-between align-items-center flex-wrap gap-2",
        shiny::div(class = "panel-title", "Data dictionary"),
        shiny::div(
          shiny::downloadButton(ns("dl_filtered"), "Download filtered data (CSV)", class = "btn-sm btn-primary"),
          shiny::downloadButton(ns("dl_dict"), "Download dictionary", class = "btn-sm btn-outline-dark")
        )
      ),
      DT::DTOutput(ns("dict"), fill = FALSE)
    )
  )
}

methods_server <- function(id, data) {
  shiny::moduleServer(id, function(input, output, session) {
    dict <- data_dictionary()
    output$dict <- DT::renderDT(dt_table(dict, page_length = 12))
    output$dl_filtered <- shiny::downloadHandler(
      filename = function() sprintf("westside_str_filtered_%s.csv", format(Sys.Date(), "%Y%m%d")),
      content = function(file) utils::write.csv(data(), file, row.names = FALSE)
    )
    output$dl_dict <- shiny::downloadHandler(
      filename = "westside_str_data_dictionary.csv",
      content = function(file) utils::write.csv(dict, file, row.names = FALSE)
    )
  })
}

about_ui <- function(id, meta) {
  shiny::tagList(
    page_intro("About this project", "Why the explorer was built, who made it and where the data comes from."),
    bslib::layout_columns(
      col_widths = c(7, 5), fill = FALSE,
      bslib::card(
        card_title("Why this exists"),
        shiny::p("The neighborhoods around UCLA have some of the tightest rental markets in Los Angeles. Every whole apartment listed on a short-term rental platform year-round is one fewer unit for students, staff and long-term residents, and short-term demand from campus visitors, conferences and medical-center patients keeps those listings busy."),
        shiny::p("Westside STR Explorer asks four questions:"),
        shiny::tags$ol(
          shiny::tags$li("How are listings spread across the Westside, and do a few neighborhoods carry most of them?"),
          shiny::tags$li("How do prices vary with room type, guest capacity and distance from campus?"),
          shiny::tags$li("Who operates these listings: individual residents or commercial hosts?"),
          shiny::tags$li("For someone who needs a short stay near campus, what is a fair price, and where is the best value?")),
        shiny::p("The app is built so anyone can investigate these questions without writing code, and so every number traces back to a documented, reproducible pipeline.")
      ),
      shiny::div(
        bslib::card(
          card_title("Author"),
          shiny::p(shiny::strong(APP_AUTHOR)),
          shiny::p(class = "small text-muted", "Design, data pipeline, analysis and application development.")
        ),
        bslib::card(
          card_title("Built with"),
          shiny::p(class = "small",
                   "R, Shiny, bslib, leaflet, leaflet.extras, plotly, DT and sf, with data handling in base R. Set in Public Sans. Basemaps from Esri and OpenStreetMap contributors.")
        ),
        bslib::card(
          card_title("Documentation and source"),
          shiny::p(class = "small",
                   "Full documentation, including the user guide, specification and methodology, is at ",
                   shiny::a("henglongdang.github.io/westside-str-explorer", href = DOCS_URL, target = "_blank", rel = "noopener", .noWS = "after"),
                   ". The source is on ",
                   shiny::a("GitHub", href = REPO_URL, target = "_blank", rel = "noopener", .noWS = "after"), ".")
        ),
        bslib::card(
          card_title("Data credit"),
          shiny::p(class = "small",
                   "Listing data from ", shiny::a("Inside Airbnb", href = "https://insideairbnb.com", target = "_blank"),
                   sprintf(" (Los Angeles, %s), licensed under ", fmt_date_us(meta$snapshot_date)),
                   shiny::a("CC BY 4.0", href = "https://creativecommons.org/licenses/by/4.0/", target = "_blank"),
                   ". This project is independent and not affiliated with Airbnb, Inside Airbnb or UCLA.")
        ),
        bslib::card(
          card_title("License"),
          shiny::p(class = "small",
                   sprintf("© 2026 %s. All rights reserved. The source code, design and documentation may be viewed but not copied, modified or redistributed without written permission. See the LICENSE file.", APP_AUTHOR))
        )
      )
    )
  )
}
