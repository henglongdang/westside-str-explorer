# =============================================================================
#  mod_estimator.R: price estimator / "is this a fair price?" checker
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

#' Fit the estimator model once on all listings with complete features.
#'
#' log(price) is modeled on room type, neighborhood, size, bathroom type,
#' distance to UCLA and whether the listing requires a 30+ night stay
#' (monthly listings advertise much lower nightly rates).
fit_estimator <- function(listings) {
  d <- listings[!is.na(listings$bedrooms) & !is.na(listings$bathrooms), ]
  d$room_type <- droplevels(d$room_type)
  d$neighborhood <- droplevels(d$neighborhood)
  d$bedrooms_c  <- pmin(d$bedrooms, 6)
  d$bathrooms_c <- pmin(d$bathrooms, 5)
  d$guests_c    <- pmin(d$accommodates, 12)
  d$monthly     <- d$minimum_nights >= 30
  m <- stats::lm(log(price) ~ room_type + neighborhood + guests_c + bedrooms_c +
                   bathrooms_c + bath_shared + dist_ucla_km + monthly, data = d)
  list(model = m, n = nrow(d), r2 = summary(m)$r.squared,
       rooms = levels(d$room_type), hoods = levels(d$neighborhood))
}

estimator_ui <- function(id, est) {
  ns <- shiny::NS(id)
  shiny::tagList(
    page_intro("Price estimator",
               "Describe a place and drop a pin to see what comparable Westside listings charge. Hosts can use it to sanity-check a price; renters can use it to judge whether an asking price is fair. The estimate comes from a regression fitted on ",
               fmt_num(est$n), sprintf(" listings (R\u00b2 = %.2f).", est$r2)),
    bslib::layout_columns(
      col_widths = c(4, 8), fill = FALSE,
      bslib::card(
        fillable = FALSE,
        card_title("1. Describe the place"),
        shiny::selectInput(ns("room"), "Room type", choices = est$rooms, selected = "Entire home/apt"),
        shiny::radioButtons(ns("stay"), "Minimum stay", inline = TRUE,
                            choices = c("Nightly (under 30)" = "short", "Monthly (30+)" = "monthly")),
        shiny::div(class = "input-grid",
          shiny::numericInput(ns("guests"), "Guests", value = 2, min = 1, max = 16, step = 1),
          shiny::numericInput(ns("bedrooms"), "Bedrooms", value = 1, min = 0, max = 10, step = 1),
          shiny::numericInput(ns("baths"), "Bathrooms", value = 1, min = 0, max = 8, step = 0.5),
          shiny::div(class = "pt-4", shiny::checkboxInput(ns("shared"), "Shared bath", FALSE))
        ),
        shiny::numericInput(ns("asking"), "Asking price to check (optional, USD)", value = NA, min = 0, step = 5),
        shiny::hr(),
        shiny::div(class = "subhead", "2. Drop a pin", info_tip("Click anywhere inside the outlined neighborhoods. The neighborhood and distance to UCLA update automatically.")),
        leaflet::leafletOutput(ns("pin_map"), height = "280px"),
        shiny::uiOutput(ns("pin_info"))
      ),
      shiny::div(
        figure_row(
          kpi_box("Estimated nightly price", shiny::textOutput(ns("est")), "tag", theme = "dark",
                  caption = shiny::textOutput(ns("est_range"), inline = TRUE)),
          kpi_box("Comparable median", shiny::textOutput(ns("comp_med")), "people",
                  caption = shiny::textOutput(ns("comp_n"), inline = TRUE)),
          kpi_box("Asking price verdict", shiny::textOutput(ns("verdict")), "clipboard-check",
                  caption = shiny::textOutput(ns("verdict_sub"), inline = TRUE))
        ),
        bslib::card(
          full_screen = TRUE,
          card_title("Where the estimate sits",
                     "Prices of all listings of the same room type and stay type. The band is the 80% prediction interval; the dashed line is your asking price."),
          plotly::plotlyOutput(ns("dist_plot"), height = "260px")
        ),
        bslib::card(
          card_title("Most comparable listings",
                     "Same room type, stay type and similar size, ranked by distance from your pin."),
          DT::DTOutput(ns("comps"), fill = FALSE)
        )
      )
    ),
    callout(type = "caution",
            "Estimates describe advertised prices in one snapshot (September 2026). They leave out amenities, views, seasonality and fees, so treat them as a starting point, not an appraisal.")
  )
}

estimator_server <- function(id, listings, geo, est) {
  shiny::moduleServer(id, function(input, output, session) {

    pin <- shiny::reactiveVal(list(lat = 34.0635, lng = -118.4455))
    ready <- map_ready(input, "pin_map")

    output$pin_map <- leaflet::renderLeaflet({
      leaflet::leaflet(geo) |>
        add_basemaps() |>
        leaflet::addPolygons(color = PAL$accent4, weight = 1, fillOpacity = 0.04,
                             label = ~neighborhood) |>
        add_ucla_marker(popup = NULL) |>
        leaflet::setView(UCLA_LON, UCLA_LAT - 0.01, zoom = 11)
    })

    shiny::observe({
      shiny::req(ready())
      p <- pin()
      leaflet::leafletProxy("pin_map") |>
        leaflet::clearGroup("pin") |>
        leaflet::addCircleMarkers(lng = p$lng, lat = p$lat, group = "pin", radius = 7,
                                  color = "#FFFFFF", weight = 2.5, opacity = 1,
                                  fillColor = PAL$accent, fillOpacity = 1)
    })

    set_pin <- function(click) {
      if (!is.null(click)) pin(list(lat = click$lat, lng = click$lng))
    }
    shiny::observeEvent(input$pin_map_click, set_pin(input$pin_map_click))
    shiny::observeEvent(input$pin_map_shape_click, set_pin(input$pin_map_shape_click))

    location <- shiny::reactive({
      p <- pin()
      pt <- sf::st_sfc(sf::st_point(c(p$lng, p$lat)), crs = sf::st_crs(geo))
      hit <- suppressMessages(sf::st_intersects(pt, geo))[[1]]
      list(lat = p$lat, lng = p$lng,
           hood = if (length(hit)) geo$neighborhood[hit[1]] else NA_character_,
           dist = haversine_km(p$lat, p$lng, UCLA_LAT, UCLA_LON))
    })

    output$pin_info <- shiny::renderUI({
      loc <- location()
      if (is.na(loc$hood))
        return(callout(type = "caution", "That point is outside the 17 study neighborhoods. Click inside an outlined area."))
      shiny::div(class = "pin-info",
        shiny::strong(loc$hood, .noWS = "after"),
        sprintf(", %.1f km from UCLA: about %s on foot or %s by bike.", loc$dist,
                fmt_minutes(travel_minutes(loc$dist, "walk")),
                fmt_minutes(travel_minutes(loc$dist, "bike"))))
    })

    prediction <- shiny::reactive({
      loc <- location()
      shiny::req(!is.na(loc$hood), input$guests, !is.na(input$bedrooms), !is.na(input$baths))
      nd <- data.frame(room_type = factor(input$room, levels = est$rooms),
                       neighborhood = factor(loc$hood, levels = est$hoods),
                       guests_c = min(input$guests, 12), bedrooms_c = min(input$bedrooms, 6),
                       bathrooms_c = min(input$baths, 5), bath_shared = isTRUE(input$shared),
                       dist_ucla_km = loc$dist, monthly = input$stay == "monthly")
      pr <- exp(stats::predict(est$model, nd, interval = "prediction", level = 0.8))
      list(fit = pr[1, "fit"], lo = pr[1, "lwr"], hi = pr[1, "upr"])
    })

    same_stay <- function(d) {
      mn <- d$minimum_nights
      d[!is.na(mn) & (if (input$stay == "monthly") mn >= 30 else mn < 30), ]
    }

    comps <- shiny::reactive({
      loc <- location()
      d <- same_stay(listings[listings$room_type == input$room &
                              abs(listings$accommodates - input$guests) <= 1, ])
      if (!is.na(input$bedrooms) && input$room == "Entire home/apt")
        d <- d[!is.na(d$bedrooms) & abs(d$bedrooms - input$bedrooms) <= 1, ]
      d$km_from_pin <- haversine_km(loc$lat, loc$lng, d$latitude, d$longitude)
      utils::head(d[order(d$km_from_pin), ], 15)
    })

    output$est <- shiny::renderText(fmt_dollar(prediction()$fit))
    output$est_range <- shiny::renderText({
      p <- prediction(); sprintf("80%% range %s to %s", fmt_dollar(p$lo), fmt_dollar(p$hi))
    })
    output$comp_med <- shiny::renderText({
      d <- comps(); if (!nrow(d)) "-" else fmt_dollar(median(d$price))
    })
    output$comp_n <- shiny::renderText({
      d <- comps(); if (!nrow(d)) "No close matches" else
        sprintf("%d nearest matches, within %.1f km", nrow(d), max(d$km_from_pin))
    })

    verdict <- shiny::reactive({
      a <- input$asking
      if (is.null(a) || is.na(a) || a <= 0) return(NULL)
      p <- prediction()
      list(label = if (a < p$lo) "Below typical" else if (a > p$hi) "Above typical" else "Within range",
           pct = (a / p$fit - 1))
    })
    output$verdict <- shiny::renderText({ v <- verdict(); if (is.null(v)) "-" else v$label })
    output$verdict_sub <- shiny::renderText({
      v <- verdict()
      if (is.null(v)) "Enter an asking price to check it" else
        sprintf("%s %s the estimate", fmt_pct(abs(v$pct)), if (v$pct >= 0) "above" else "below")
    })

    output$dist_plot <- plotly::renderPlotly({
      p <- prediction()
      v <- same_stay(listings[listings$room_type == input$room, ])$price
      shapes <- list(
        list(type = "rect", xref = "x", yref = "paper", x0 = log10(p$lo), x1 = log10(p$hi),
             y0 = 0, y1 = 1, fillcolor = PAL$accent, opacity = 0.15, line = list(width = 0)),
        list(type = "line", xref = "x", yref = "paper", x0 = log10(p$fit), x1 = log10(p$fit),
             y0 = 0, y1 = 1, line = list(color = PAL$accent, width = 3)))
      a <- input$asking
      if (!is.null(a) && !is.na(a) && a > 0)
        shapes[[3]] <- list(type = "line", xref = "x", yref = "paper", x0 = log10(a), x1 = log10(a),
                            y0 = 0, y1 = 1, line = list(color = PAL$ink, width = 2, dash = "dash"))
      ticks <- c(50, 100, 200, 500, 1000, 2000, 5000)
      plotly::plot_ly(x = log10(v), type = "histogram", nbinsx = 45,
                      marker = list(color = "#DCDFDB", line = list(color = "#fff", width = 0.5)),
                      hovertemplate = "%{y} listings<extra></extra>") |>
        style_plotly(xlab = paste(input$room, "nightly price"), ylab = "Listings", legend = FALSE) |>
        plotly::layout(shapes = shapes,
                       xaxis = list(tickvals = log10(ticks),
                                    ticktext = paste0("$", format(ticks, big.mark = ",", trim = TRUE))))
    })

    output$comps <- DT::renderDT({
      d <- comps()
      shiny::validate(shiny::need(nrow(d) > 0, "No comparable listings found. Try a different size or room type."))
      tbl <- data.frame(
        Listing = sprintf("<a href='%s' target='_blank' rel='noopener'>%s</a>", d$listing_url, html_escape(substr(d$name, 1, 48))),
        Area = as.character(d$neighborhood),
        Sleeps = d$accommodates,
        Beds = d$bedrooms,
        Price = d$price,
        Rating = d$review_scores_rating,
        `From pin (km)` = round(d$km_from_pin, 2),
        check.names = FALSE)
      dt_table(tbl, page_length = 8, escape = FALSE) |>
        DT::formatCurrency("Price", digits = 0) |>
        DT::formatRound("Rating", 2)
    })
  })
}
