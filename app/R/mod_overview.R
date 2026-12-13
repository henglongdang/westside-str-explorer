# =============================================================================
#  mod_overview.R: landing page with the opening map, headline figures and
#  auto-written findings
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

overview_ui <- function(id) {
  ns <- shiny::NS(id)
  shiny::tagList(
    hero_banner(leaflet::leafletOutput(ns("dot_map"), height = "100%")),
    shiny::div(class = "section-label", "For the listings selected in the sidebar"),
    figure_row(
      kpi_box("listings", shiny::textOutput(ns("k_n"), inline = TRUE)),
      kpi_box("median nightly price", shiny::textOutput(ns("k_price"), inline = TRUE)),
      kpi_box("are entire homes", shiny::textOutput(ns("k_entire"), inline = TRUE)),
      kpi_box("belong to hosts with more than one listing", shiny::textOutput(ns("k_multi"), inline = TRUE)),
      kpi_box("median distance to campus", shiny::textOutput(ns("k_dist"), inline = TRUE)),
      kpi_box("require a stay of 30 nights or more", shiny::textOutput(ns("k_long"), inline = TRUE))
    ),
    bslib::layout_columns(
      col_widths = c(5, 7), fill = FALSE,
      bslib::card(
        class = "panel-plain",
        card_title("What stands out",
                   "Written from the current selection; it changes with the sidebar."),
        shiny::uiOutput(ns("insights"))
      ),
      bslib::card(
        full_screen = TRUE,
        card_title("Listings by neighborhood", "Stacked by room type."),
        plotly::plotlyOutput(ns("hood_bar"), height = "380px")
      )
    ),
    bslib::layout_columns(
      col_widths = c(7, 5), fill = FALSE,
      bslib::card(
        full_screen = TRUE,
        card_title("Price by distance from campus",
                   "Median nightly price in each distance band. Bands with fewer than three listings are left out."),
        plotly::plotlyOutput(ns("dist_price"), height = "320px")
      ),
      bslib::card(
        full_screen = TRUE,
        card_title("Who runs the listings",
                   "Share of listings by how many Los Angeles listings the host has."),
        plotly::plotlyOutput(ns("host_donut"), height = "320px")
      )
    )
  )
}

overview_server <- function(id, data) {
  shiny::moduleServer(id, function(input, output, session) {

    has_rows <- function(df) nrow(df) > 0

    output$k_n      <- shiny::renderText(fmt_num(nrow(data())))
    output$k_price  <- shiny::renderText({ df <- data(); if (has_rows(df)) fmt_dollar(median(df$price)) else "-" })
    output$k_entire <- shiny::renderText({ df <- data(); if (has_rows(df)) fmt_pct(mean(df$room_type == "Entire home/apt")) else "-" })
    output$k_multi  <- shiny::renderText({ df <- data(); if (has_rows(df)) fmt_pct(mean(df$calculated_host_listings_count > 1)) else "-" })
    output$k_dist   <- shiny::renderText({ df <- data(); if (has_rows(df)) paste(fmt_num(median(df$dist_ucla_km), 1), "km") else "-" })
    output$k_long   <- shiny::renderText({ df <- data(); if (has_rows(df)) fmt_pct(mean(df$minimum_nights >= 30, na.rm = TRUE)) else "-" })

    output$insights <- shiny::renderUI({
      df <- data()
      if (!has_rows(df)) return(callout("No listings match the current filters. Try widening the price range or adding neighborhoods.", type = "caution"))

      by_hood <- sort(table(df$neighborhood), decreasing = TRUE)
      top_hood <- names(by_hood)[1]
      med_hood <- tapply(df$price, df$neighborhood, median)
      med_hood <- med_hood[!is.na(med_hood) & table(df$neighborhood)[names(med_hood)] >= 10]

      near <- df$dist_ucla_km < 3
      near_txt <- if (sum(near) >= 5 && sum(!near) >= 5) {
        d <- median(df$price[near]) - median(df$price[!near])
        sprintf("Listings within 3 km of campus have a median price of %s, %s %s than listings farther out.",
                fmt_dollar(median(df$price[near])), fmt_dollar(abs(d)),
                if (d >= 0) "more" else "less")
      } else "Not enough listings on both sides of the 3 km line to compare near and far."

      top_hosts <- sort(table(df$host_id), decreasing = TRUE)
      top10_share <- sum(head(top_hosts, 10)) / nrow(df)

      items <- list(
        shiny::tags$p(shiny::HTML(sprintf("<b>%s</b> has the most listings (%s, or %s of the filtered set).",
                       html_escape(top_hood), fmt_num(by_hood[1]), fmt_pct(by_hood[1] / nrow(df))))),
        if (length(med_hood) >= 2)
          shiny::tags$p(shiny::HTML(sprintf("The priciest neighborhood by median is <b>%s</b> (%s); the least expensive is <b>%s</b> (%s).",
                         names(which.max(med_hood)), fmt_dollar(max(med_hood)),
                         names(which.min(med_hood)), fmt_dollar(min(med_hood))))),
        shiny::tags$p(near_txt),
        shiny::tags$p(shiny::HTML(sprintf("The 10 largest hosts control <b>%s</b> of these listings, and <b>%s</b> come from hosts with more than one listing.",
                       fmt_pct(top10_share), fmt_pct(mean(df$calculated_host_listings_count > 1))))),
        shiny::tags$p(sprintf("The typical listing is open %s nights over the next year, and %s require a stay of 30 nights or more.",
                       fmt_num(median(df$availability_365)), fmt_pct(mean(df$minimum_nights >= 30, na.rm = TRUE))))
      )
      shiny::div(class = "findings", items)
    })

    output$hood_bar <- plotly::renderPlotly({
      df <- data()
      if (!has_rows(df)) return(empty_plotly())
      tab <- as.data.frame(table(neighborhood = df$neighborhood, room_type = df$room_type))
      tab <- tab[tab$Freq > 0, ]
      ord <- names(sort(table(df$neighborhood)))
      tab$neighborhood <- factor(tab$neighborhood, levels = ord)
      plotly::plot_ly(tab, y = ~neighborhood, x = ~Freq, color = ~room_type,
                      colors = ROOM_COLORS, type = "bar", orientation = "h",
                      hovertemplate = "%{y}<br>%{x} listings<extra>%{fullData.name}</extra>") |>
        plotly::layout(barmode = "stack", yaxis = list(dtick = 1)) |>
        style_plotly(xlab = "Listings", ylab = NULL)
    })

    output$dist_price <- plotly::renderPlotly({
      df <- data()
      if (!has_rows(df)) return(empty_plotly())
      agg <- stats::aggregate(price ~ distance_band + room_type, data = df,
                              FUN = function(v) c(med = median(v), n = length(v)))
      agg <- do.call(data.frame, agg)
      names(agg) <- c("band", "room_type", "median", "n")
      agg <- agg[agg$n >= 3, ]
      if (!nrow(agg)) return(empty_plotly("Not enough listings per band."))
      plotly::plot_ly(agg, x = ~band, y = ~median, color = ~room_type, colors = ROOM_COLORS,
                      type = "scatter", mode = "lines+markers",
                      marker = list(size = 9), line = list(width = 2.5),
                      text = ~n,
                      hovertemplate = "%{x}<br>Median $%{y:,.0f}<br>%{text} listings<extra>%{fullData.name}</extra>") |>
        style_plotly(xlab = "Distance from UCLA", ylab = "Median nightly price (USD)") |>
        plotly::layout(yaxis = list(tickprefix = "$"))
    })

    output$host_donut <- plotly::renderPlotly({
      df <- data()
      if (!has_rows(df)) return(empty_plotly())
      tab <- as.data.frame(table(host_type = df$host_type))
      tab$share <- tab$Freq / sum(tab$Freq)
      tab$host_type <- factor(tab$host_type, levels = rev(levels(tab$host_type)))
      plotly::plot_ly(tab, y = ~host_type, x = ~share, type = "bar", orientation = "h",
                      marker = list(color = PAL$accent),
                      text = ~fmt_pct(share), textposition = "outside",
                      textfont = list(color = PAL$ink, size = 12),
                      cliponaxis = FALSE,
                      customdata = ~Freq,
                      hovertemplate = "%{y}<br>%{customdata} listings<extra></extra>") |>
        style_plotly(xlab = NULL, ylab = NULL) |>
        plotly::layout(showlegend = FALSE, bargap = 0.45,
                       xaxis = list(visible = FALSE, range = c(0, max(tab$share) * 1.2)))
    })

    # Opening dot map: every listing in the selection, fixed view.
    dot_ready <- map_ready(input, "dot_map")
    output$dot_map <- leaflet::renderLeaflet({
      leaflet::leaflet(options = leaflet::leafletOptions(
        zoomControl = FALSE, dragging = FALSE, scrollWheelZoom = FALSE,
        doubleClickZoom = FALSE, touchZoom = FALSE, boxZoom = FALSE,
        keyboard = FALSE, attributionControl = TRUE)) |>
        leaflet::addProviderTiles("Esri.WorldGrayCanvas") |>
        leaflet::fitBounds(-118.545, 33.975, -118.375, 34.1)
    })

    shiny::observe({
      df <- data()
      shiny::req(dot_ready())
      leaflet::leafletProxy("dot_map", data = df) |>
        leaflet::clearGroup("dots") |>
        leaflet::addCircleMarkers(lng = ~longitude, lat = ~latitude, group = "dots",
                                  radius = 1.8, stroke = FALSE,
                                  fillColor = PAL$accent, fillOpacity = 0.55) |>
        leaflet::clearGroup("ucla") |>
        add_ucla_marker(group = "ucla", popup = NULL)
    })
  })
}
