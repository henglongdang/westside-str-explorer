# =============================================================================
#  mod_neighborhoods.R: side-by-side neighborhood comparison
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

HOOD_METRICS <- c(
  "Listings"                     = "listings",
  "Median nightly price"         = "median_price",
  "Median price per guest"       = "median_ppg",
  "Share entire homes"           = "share_entire",
  "Share from multi-listing hosts" = "share_multi",
  "Share with 30+ night minimum" = "share_long",
  "Median days available / yr"   = "median_avail",
  "Median guest rating"          = "median_rating",
  "Median est. annual revenue"   = "median_revenue",
  "Median distance to UCLA (km)" = "median_dist"
)

#' One row per neighborhood with every comparison metric.
hood_summary <- function(df) {
  if (!nrow(df)) return(NULL)
  split_df <- split(df, droplevels(df$neighborhood))
  out <- do.call(rbind, lapply(names(split_df), function(h) {
    d <- split_df[[h]]
    data.frame(
      neighborhood  = h,
      region         = as.character(d$region[1]),
      listings       = nrow(d),
      median_price   = median(d$price),
      mean_price     = mean(d$price),
      median_ppg     = median(d$price_per_guest),
      share_entire   = mean(d$room_type == "Entire home/apt"),
      share_multi    = mean(d$calculated_host_listings_count > 1),
      share_long     = mean(d$minimum_nights >= 30, na.rm = TRUE),
      median_avail   = median(d$availability_365),
      median_rating  = suppressWarnings(median(d$review_scores_rating, na.rm = TRUE)),
      median_revenue = median(d$estimated_revenue_l365d, na.rm = TRUE),
      median_dist    = median(d$dist_ucla_km),
      stringsAsFactors = FALSE
    )
  }))
  out[order(-out$listings), ]
}

metric_label <- function(key) names(HOOD_METRICS)[HOOD_METRICS == key]

metric_format <- function(key, x) {
  switch(key,
         listings = fmt_num(x),
         median_price = , median_ppg = , median_revenue = fmt_dollar(x),
         share_entire = , share_multi = , share_long = fmt_pct(x),
         median_avail = fmt_num(x),
         median_rating = fmt_num(x, 2),
         median_dist = paste(fmt_num(x, 1), "km"))
}

neighborhoods_ui <- function(id) {
  ns <- shiny::NS(id)
  shiny::tagList(
    page_intro("Compare neighborhoods",
               "Pick a measure to map and rank all 17 neighborhoods, then use the charts and table below to compare them. Neighborhoods with fewer than 10 matching listings are shown faded because their numbers are less reliable."),
    bslib::layout_columns(
      col_widths = c(7, 5), fill = FALSE,
      bslib::card(
        full_screen = TRUE,
        bslib::card_header(
          class = "d-flex align-items-center gap-3 flex-wrap",
          shiny::div(class = "panel-title", "Map of"),
          shiny::div(class = "inline-select",
                     shiny::selectInput(ns("metric"), NULL, choices = HOOD_METRICS,
                                        selected = "median_price", width = "260px"))
        ),
        leaflet::leafletOutput(ns("choropleth"), height = "420px")
      ),
      bslib::card(
        full_screen = TRUE,
        card_title("Ranking", "Neighborhoods ordered by the selected measure. The five core neighborhoods are in blue."),
        plotly::plotlyOutput(ns("rank_bar"), height = "420px")
      )
    ),
    bslib::layout_columns(
      col_widths = c(6, 6), fill = FALSE,
      bslib::card(
        full_screen = TRUE,
        card_title("Room-type mix", "Share of each neighborhood's listings by room type."),
        plotly::plotlyOutput(ns("room_mix"), height = "380px")
      ),
      bslib::card(
        full_screen = TRUE,
        card_title("Price spread", "Box plots of nightly price (log scale). The box covers the middle 50% of listings and the line marks the median."),
        plotly::plotlyOutput(ns("price_box"), height = "380px")
      )
    ),
    bslib::layout_columns(
      col_widths = c(6, 6), fill = FALSE,
      bslib::card(
        full_screen = TRUE,
        card_title("Calendar availability", "Days open on the calendar over the next 365 days. This is not the same as booked nights."),
        plotly::plotlyOutput(ns("avail_box"), height = "340px")
      ),
      bslib::card(
        full_screen = TRUE,
        card_title("Distance from campus", "Straight-line distance from each listing to central UCLA."),
        plotly::plotlyOutput(ns("dist_box"), height = "340px")
      )
    ),
    bslib::card(
      card_title("Comparison table", "Every measure for every neighborhood. Click a column header to sort."),
      DT::DTOutput(ns("table"), fill = FALSE)
    )
  )
}

neighborhoods_server <- function(id, data, geo) {
  shiny::moduleServer(id, function(input, output, session) {

    summ <- shiny::reactive(hood_summary(data()))
    ready <- map_ready(input, "choropleth")

    output$choropleth <- leaflet::renderLeaflet({
      leaflet::leaflet(geo, options = leaflet::leafletOptions(zoomSnap = 0.25)) |>
        add_basemaps() |>
        leaflet::fitBounds(-118.57, 33.97, -118.37, 34.12) |>
        add_ucla_marker()
    })

    shiny::observe({
      shiny::req(ready())
      s <- summ()
      key <- input$metric
      g <- geo
      vals <- if (is.null(s)) rep(NA_real_, nrow(g)) else s[[key]][match(g$neighborhood, s$neighborhood)]
      n <- if (is.null(s)) rep(0, nrow(g)) else s$listings[match(g$neighborhood, s$neighborhood)]
      n[is.na(n)] <- 0
      pal <- leaflet::colorNumeric(c("#EEF0EC", SEQ_RAMP[c(2, 4, 6, 7)]),
                                   domain = range(vals, na.rm = TRUE, finite = TRUE),
                                   na.color = "#ECEEEB")
      if (all(is.na(vals))) pal <- function(x) rep("#ECEEEB", length(x))
      labels <- sprintf("<b>%s</b><br>%s: %s<br>%s listings",
                        g$neighborhood, metric_label(key),
                        ifelse(is.na(vals), "no data", metric_format(key, vals)), n)
      proxy <- leaflet::leafletProxy("choropleth", data = g) |>
        leaflet::clearGroup("hoods") |> leaflet::removeControl("legend") |>
        leaflet::addPolygons(group = "hoods", fillColor = pal(vals),
                             fillOpacity = ifelse(n >= 10, 0.78, 0.3),
                             color = ifelse(g$region == REGIONS[1], PAL$ink, "#FFFFFF"),
                             weight = ifelse(g$region == REGIONS[1], 2, 1),
                             label = lapply(labels, shiny::HTML),
                             highlightOptions = leaflet::highlightOptions(weight = 3, color = PAL$ink,
                                                                          bringToFront = TRUE))
      if (!all(is.na(vals))) {
        proxy |> leaflet::addLegend("bottomright", pal = pal, values = vals[!is.na(vals)],
                                    title = metric_label(key), layerId = "legend", opacity = 0.9,
                                    labFormat = function(type, x) metric_format(key, x))
      }
    })

    output$rank_bar <- plotly::renderPlotly({
      s <- summ()
      if (is.null(s)) return(empty_plotly())
      key <- input$metric
      s <- s[!is.na(s[[key]]), ]
      s <- s[order(s[[key]]), ]
      s$neighborhood <- factor(s$neighborhood, levels = s$neighborhood)
      cols <- ifelse(s$region == REGIONS[1], PAL$accent, PAL$accent4)
      plotly::plot_ly(s, y = ~neighborhood, x = s[[key]], type = "bar", orientation = "h",
                      marker = list(color = cols, opacity = ifelse(s$listings >= 10, 1, 0.4)),
                      text = metric_format(key, s[[key]]), textposition = "outside",
                      cliponaxis = FALSE,
                      hovertemplate = paste0("%{y}<br>", metric_label(key), ": %{text}<br>",
                                             s$listings, " listings<extra></extra>")) |>
        style_plotly(xlab = metric_label(key), legend = FALSE) |>
        plotly::layout(xaxis = list(range = c(0, max(s[[key]]) * 1.22)),
                       yaxis = list(dtick = 1))
    })

    output$room_mix <- plotly::renderPlotly({
      df <- data()
      if (!nrow(df)) return(empty_plotly())
      tab <- as.data.frame(prop.table(table(df$neighborhood, df$room_type), 1))
      names(tab) <- c("neighborhood", "room_type", "share")
      tab <- tab[!is.na(tab$share), ]
      ent <- tab[tab$room_type == "Entire home/apt", ]
      tab$neighborhood <- factor(tab$neighborhood, levels = ent$neighborhood[order(ent$share)])
      plotly::plot_ly(tab, y = ~neighborhood, x = ~share, color = ~room_type, colors = ROOM_COLORS,
                      type = "bar", orientation = "h",
                      hovertemplate = "%{y}<br>%{x:.0%}<extra>%{fullData.name}</extra>") |>
        style_plotly(xlab = "Share of listings") |>
        plotly::layout(barmode = "stack", xaxis = list(tickformat = ".0%"),
                       yaxis = list(dtick = 1))
    })

    box_plot <- function(df, y, ylab, log = FALSE, prefix = "") {
      ord <- names(sort(tapply(df[[y]], droplevels(df$neighborhood), median)))
      df$neighborhood <- factor(as.character(df$neighborhood), levels = ord)
      p <- plotly::plot_ly(df, x = ~neighborhood, y = df[[y]], type = "box",
                           color = ~region, colors = REGION_COLORS,
                           boxpoints = FALSE, line = list(width = 1.5)) |>
        style_plotly(xlab = NULL, ylab = ylab) |>
        plotly::layout(boxmode = "overlay")
      if (log) p <- p |> plotly::layout(yaxis = log_price_axis(ylab))
      p
    }

    output$price_box <- plotly::renderPlotly({
      df <- data(); if (!nrow(df)) return(empty_plotly())
      box_plot(df, "price", "Nightly price (USD, log scale)", log = TRUE, prefix = "$")
    })
    output$avail_box <- plotly::renderPlotly({
      df <- data(); if (!nrow(df)) return(empty_plotly())
      box_plot(df, "availability_365", "Days available in next year")
    })
    output$dist_box <- plotly::renderPlotly({
      df <- data(); if (!nrow(df)) return(empty_plotly())
      box_plot(df, "dist_ucla_km", "Distance to UCLA (km)")
    })

    output$table <- DT::renderDT({
      s <- summ()
      shiny::validate(shiny::need(!is.null(s), "No listings match the current filters."))
      tbl <- data.frame(
        Neighborhood = s$neighborhood,
        Region = ifelse(s$region == REGIONS[1], "Core", "Westside"),
        Listings = s$listings,
        `Median price` = s$median_price,
        `Mean price` = s$mean_price,
        `Median $/guest` = s$median_ppg,
        `Entire homes` = s$share_entire,
        `Multi-listing hosts` = s$share_multi,
        `30+ night min.` = s$share_long,
        `Days open/yr` = s$median_avail,
        Rating = s$median_rating,
        `Est. revenue/yr` = s$median_revenue,
        `Dist. (km)` = s$median_dist,
        check.names = FALSE
      )
      dt_table(tbl, page_length = 17) |>
        DT::formatCurrency(c("Median price", "Mean price", "Median $/guest", "Est. revenue/yr"), digits = 0) |>
        DT::formatPercentage(c("Entire homes", "Multi-listing hosts", "30+ night min."), 0) |>
        DT::formatRound(c("Rating"), 2) |>
        DT::formatRound(c("Dist. (km)"), 1)
    })
  })
}
