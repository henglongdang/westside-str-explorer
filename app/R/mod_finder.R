# =============================================================================
#  mod_finder.R: Rental Finder (criteria in, ranked shortlist out)
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

finder_ui <- function(id) {
  ns <- shiny::NS(id)
  shiny::tagList(
    page_intro("Rental finder",
               "Visiting campus, starting a summer program, or looking for a short-term place between leases? Set your must-haves and get a ranked shortlist. Results are scored on price per guest (compared with the same room type), closeness to UCLA and guest rating. This page uses its own criteria and ignores the sidebar filters."),
    bslib::layout_columns(
      col_widths = c(3, 9), fill = FALSE,
      bslib::card(
        fillable = FALSE,
        card_title("Your criteria"),
        shiny::numericInput(ns("budget"), "Max nightly budget (USD)", value = 250, min = 50, step = 10),
        shiny::numericInput(ns("guests"), "Guests", value = 2, min = 1, max = 16),
        shiny::checkboxGroupInput(ns("rooms"), "Room type", choices = names(ROOM_COLORS),
                                  selected = c("Entire home/apt", "Private room")),
        shiny::selectInput(ns("commute"), "Max commute to UCLA",
                           choices = c("15 min walk" = "walk15", "30 min walk" = "walk30",
                                       "15 min bike" = "bike15", "30 min bike" = "bike30",
                                       "Anywhere on the Westside" = "any"),
                           selected = "bike15"),
        shiny::radioButtons(ns("stay"), "Length of stay",
                            choices = c("A few nights" = "short", "A month or longer" = "long",
                                        "Either" = "any"), selected = "any"),
        shiny::sliderInput(ns("rating"), "Min. guest rating", min = 3, max = 5, value = 4.5, step = 0.05),
        shiny::checkboxInput(ns("allow_new"), "Include listings with no reviews", FALSE),
        shiny::checkboxInput(ns("instant"), "Instant book only", FALSE),
        shiny::checkboxInput(ns("private_bath"), "Private bathroom", FALSE),
        shiny::hr(),
        shiny::h6("Ranking weights"),
        shiny::sliderInput(ns("w_price"), "Price", 0, 1, 0.5, 0.1),
        shiny::sliderInput(ns("w_dist"), "Proximity", 0, 1, 0.3, 0.1),
        shiny::sliderInput(ns("w_rating"), "Rating", 0, 1, 0.2, 0.1)
      ),
      shiny::div(
        shiny::uiOutput(ns("summary")),
        bslib::card(
          full_screen = TRUE,
          card_title("Top 25 matches on the map", "Numbers match the rank in the shortlist. Click a row in the table to zoom to that listing."),
          leaflet::leafletOutput(ns("map"), height = "380px")
        ),
        bslib::card(
          full_screen = TRUE,
          card_title("Shortlist", "Click a row to highlight it on the map. The listing link opens Airbnb in a new tab."),
          DT::DTOutput(ns("results"), fill = FALSE)
        )
      )
    )
  )
}

finder_server <- function(id, listings) {
  shiny::moduleServer(id, function(input, output, session) {

    matches <- shiny::reactive({
      shiny::req(input$budget, input$guests)
      d <- listings[listings$price <= input$budget &
                    listings$accommodates >= input$guests &
                    listings$room_type %in% input$rooms, ]
      lim <- switch(input$commute,
                    walk15 = list("walk_min", 15), walk30 = list("walk_min", 30),
                    bike15 = list("bike_min", 15), bike30 = list("bike_min", 30), any = NULL)
      if (!is.null(lim)) d <- d[d[[lim[[1]]]] <= lim[[2]], ]
      if (input$stay == "short") d <- d[!is.na(d$minimum_nights) & d$minimum_nights < 30, ]
      if (input$stay == "long")  d <- d[!is.na(d$minimum_nights) & d$minimum_nights >= 28, ]
      ok_rating <- !is.na(d$review_scores_rating) & d$review_scores_rating >= input$rating
      if (isTRUE(input$allow_new)) ok_rating <- ok_rating | is.na(d$review_scores_rating)
      d <- d[ok_rating, ]
      if (isTRUE(input$instant)) d <- d[d$instant_bookable %in% TRUE, ]
      if (isTRUE(input$private_bath)) d <- d[!d$bath_shared, ]
      if (!nrow(d)) return(d)

      # Weighted score, 0-100.
      w <- c(input$w_price, input$w_dist, input$w_rating)
      if (sum(w) == 0) w <- c(1, 1, 1)
      w <- w / sum(w)
      price_rank <- stats::ave(d$price_per_guest, as.character(d$room_type), FUN = function(v)
        if (length(v) == 1) 1 else 1 - (rank(v) - 1) / (length(v) - 1))
      dist_score <- pmax(0, 1 - d$dist_ucla_km / 15)
      rating_score <- ifelse(is.na(d$review_scores_rating), 0.5,
                             pmax(0, (d$review_scores_rating - 3.5) / 1.5))
      d$score <- round(100 * (w[1] * price_rank + w[2] * dist_score + w[3] * rating_score))
      d <- d[order(-d$score, d$price), ]
      d$rank <- seq_len(nrow(d))
      d
    })

    output$summary <- shiny::renderUI({
      d <- matches()
      if (!nrow(d)) return(callout(type = "caution",
        "Nothing matches all of those criteria. Try raising the budget, allowing a longer commute, or lowering the minimum rating."))
      figure_row(class = "mb-3",
        kpi_box("Matches", fmt_num(nrow(d)), "check2-circle"),
        kpi_box("Median price", fmt_dollar(median(d$price)), "currency-dollar"),
        kpi_box("Cheapest", fmt_dollar(min(d$price)), "piggy-bank"),
        kpi_box("Closest", sprintf("%s walk", fmt_minutes(min(d$walk_min))), "person-walking")
      )
    })

    output$results <- DT::renderDT({
      d <- matches()
      shiny::validate(shiny::need(nrow(d) > 0, "No matches."))
      d <- utils::head(d, 200)
      tbl <- data.frame(
        `#` = d$rank,
        Listing = sprintf("<a href='%s' target='_blank' rel='noopener'>%s</a>",
                          d$listing_url, html_escape(substr(d$name, 1, 46))),
        Area = as.character(d$neighborhood),
        Type = sub("Entire home/apt", "Entire home", as.character(d$room_type)),
        Sleeps = d$accommodates,
        Price = d$price,
        Rating = d$review_scores_rating,
        Commute = sprintf("%s walk / %s bike", fmt_minutes(d$walk_min), fmt_minutes(d$bike_min)),
        `Min. nights` = d$minimum_nights,
        Score = d$score,
        check.names = FALSE)
      dt_table(tbl, page_length = 10, escape = FALSE, selection = "single") |>
        DT::formatCurrency("Price", digits = 0) |>
        DT::formatRound("Rating", 2) |>
        DT::formatStyle("Score", background = DT::styleColorBar(c(0, 100), "#DDE4EA"),
                        backgroundSize = "95% 70%", backgroundRepeat = "no-repeat",
                        backgroundPosition = "center", fontWeight = "600")
    })

    output$map <- leaflet::renderLeaflet({
      leaflet::leaflet() |>
        add_basemaps() |>
        add_ucla_marker() |>
        leaflet::setView(UCLA_LON, UCLA_LAT, 13)
    })

    ready <- map_ready(input, "map")

    shiny::observe({
      shiny::req(ready())
      d <- utils::head(matches(), 25)
      proxy <- leaflet::leafletProxy("map") |> leaflet::clearGroup("hits")
      if (!nrow(d)) return()
      proxy |>
        leaflet::addLabelOnlyMarkers(
          data = d, lng = ~longitude, lat = ~latitude, group = "hits", layerId = ~id,
          label = as.character(d$rank),
          labelOptions = leaflet::labelOptions(noHide = TRUE, direction = "center",
                                               textOnly = TRUE, className = "rank-pin")) |>
        leaflet::fitBounds(min(c(d$longitude, UCLA_LON)), min(c(d$latitude, UCLA_LAT)),
                           max(c(d$longitude, UCLA_LON)), max(c(d$latitude, UCLA_LAT)))
    })

    shiny::observeEvent(input$results_rows_selected, {
      d <- matches()
      i <- input$results_rows_selected
      shiny::req(length(i), i <= nrow(d))
      r <- d[i, ]
      leaflet::leafletProxy("map") |>
        leaflet::clearPopups() |>
        leaflet::setView(r$longitude, r$latitude, 15) |>
        leaflet::addPopups(r$longitude, r$latitude,
                           sprintf("<b>%d. %s</b><br>%s, %s a night",
                                   r$rank, html_escape(r$name), r$neighborhood, fmt_dollar(r$price)))
    })
  })
}
