# =============================================================================
#  mod_filters.R: global sidebar filters shared by the analysis pages
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

filters_ui <- function(id, listings) {
  ns <- shiny::NS(id)
  price_max <- ceiling(max(listings$price) / 50) * 50

  shiny::tagList(
    shiny::div(class = "filter-count", shiny::uiOutput(ns("count"))),

    shiny::radioButtons(
      ns("scope"), "Study area",
      choices = c("All 17 Westside neighborhoods" = "all",
                  "Core 5 around campus" = "core"),
      selected = "all"
    ),
    shiny::selectizeInput(
      ns("hoods"), "Neighborhoods",
      choices = ALL_HOODS, selected = ALL_HOODS, multiple = TRUE,
      options = list(plugins = list("remove_button"),
                     placeholder = "All neighborhoods")
    ),
    shiny::checkboxGroupInput(
      ns("rooms"), "Room type",
      choices = names(ROOM_COLORS), selected = names(ROOM_COLORS)
    ),
    shiny::sliderInput(
      ns("price"), "Nightly price (USD)",
      min = 0, max = price_max, value = c(0, price_max), step = 10, pre = "$"
    ),
    bslib::accordion(
      open = FALSE, class = "filter-accordion",
      bslib::accordion_panel(
        "More filters",
        shiny::sliderInput(ns("guests"), "Sleeps at least", min = 1, max = 16,
                           value = 1, step = 1),
        shiny::sliderInput(ns("dist"), "Within distance of UCLA (km)",
                           min = 0, max = 15, value = 15, step = 0.5, post = " km"),
        shiny::checkboxGroupInput(
          ns("stay"), "Minimum stay",
          choices = c("Under 30 nights (short stay)", "30+ nights (mid/long stay)"),
          selected = c("Under 30 nights (short stay)", "30+ nights (mid/long stay)")
        ),
        shiny::sliderInput(ns("rating"), "Guest rating at least", min = 0, max = 5,
                           value = 0, step = 0.1),
        shiny::checkboxInput(ns("unrated"), "Include listings with no reviews", TRUE),
        shiny::checkboxInput(ns("superhost"), "Superhosts only", FALSE)
      )
    ),
    shiny::actionButton(ns("reset"), "Reset filters",
                        class = "btn-outline-secondary btn-sm w-100 mt-2"),
    shiny::p(class = "filter-note",
             "Filters apply to the Overview, Map, Neighborhoods, Prices and Market pages.")
  )
}

filters_server <- function(id, listings) {
  shiny::moduleServer(id, function(input, output, session) {
    price_max <- ceiling(max(listings$price) / 50) * 50

    # Study-area switch updates the neighborhood picker.
    shiny::observeEvent(input$scope, {
      hoods <- if (input$scope == "core") CORE_HOODS else ALL_HOODS
      shiny::updateSelectizeInput(session, "hoods", choices = hoods, selected = hoods)
    }, ignoreInit = TRUE)

    shiny::observeEvent(input$reset, {
      shiny::updateRadioButtons(session, "scope", selected = "all")
      shiny::updateSelectizeInput(session, "hoods", choices = ALL_HOODS, selected = ALL_HOODS)
      shiny::updateCheckboxGroupInput(session, "rooms", selected = names(ROOM_COLORS))
      shiny::updateSliderInput(session, "price", value = c(0, price_max))
      shiny::updateSliderInput(session, "guests", value = 1)
      shiny::updateSliderInput(session, "dist", value = 15)
      shiny::updateCheckboxGroupInput(session, "stay",
        selected = c("Under 30 nights (short stay)", "30+ nights (mid/long stay)"))
      shiny::updateSliderInput(session, "rating", value = 0)
      shiny::updateCheckboxInput(session, "unrated", value = TRUE)
      shiny::updateCheckboxInput(session, "superhost", value = FALSE)
    })

    filtered <- shiny::reactive({
      hoods <- if (length(input$hoods)) input$hoods else
        if (identical(input$scope, "core")) CORE_HOODS else ALL_HOODS
      df <- listings[
        listings$neighborhood %in% hoods &
        listings$room_type %in% input$rooms &
        listings$price >= input$price[1] & listings$price <= input$price[2] &
        listings$accommodates >= input$guests &
        listings$dist_ucla_km <= input$dist &
        listings$stay_type %in% input$stay, ]

      rated_ok <- !is.na(df$review_scores_rating) & df$review_scores_rating >= input$rating
      if (isTRUE(input$unrated)) rated_ok <- rated_ok | is.na(df$review_scores_rating)
      df <- df[rated_ok, ]

      if (isTRUE(input$superhost)) df <- df[df$host_is_superhost %in% TRUE, ]
      droplevels(df, except = which(names(df) %in% c("room_type", "region", "distance_band", "host_type")))
    }) |> shiny::debounce(250)

    output$count <- shiny::renderUI({
      n <- nrow(filtered())
      shiny::tagList(
        shiny::span(class = "filter-count-n", fmt_num(n)),
        shiny::span(class = "filter-count-of", sprintf(" of %s listings", fmt_num(nrow(listings))))
      )
    })

    filtered
  })
}
