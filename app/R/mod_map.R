# =============================================================================
#  mod_map.R: interactive listing map
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

PRICE_BINS <- c(0, 100, 150, 200, 300, 500, 1000, Inf)
PRICE_RAMP <- SEQ_RAMP

map_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::card(
    full_screen = TRUE, class = "map-card",
    bslib::layout_sidebar(
      fillable = TRUE,
      sidebar = bslib::sidebar(
        position = "right", width = 270, open = "desktop", title = "Map options",
        shiny::selectInput(ns("color_by"), "Color listings by",
                           choices = c("Nightly price", "Room type", "Distance band",
                                       "Guest rating", "Host size")),
        shiny::radioButtons(ns("mode"), "Display",
                            choices = c("Points", "Clusters", "Heatmap"), inline = TRUE),
        shiny::sliderInput(ns("radius"), "Point size", min = 2, max = 10, value = 4, step = 1),
        shiny::checkboxInput(ns("size_by_guests"), "Scale points by guests", FALSE),
        shiny::actionButton(ns("zoom"), "Zoom to filtered listings",
                            class = "btn-outline-dark btn-sm w-100"),
        shiny::hr(),
        shiny::h6("In the current view"),
        shiny::uiOutput(ns("in_view")),
        shiny::p(class = "small text-muted mt-2",
                 "Click any point for details and a link to the listing. Use the ",
                 "layer button (top-left of the map) to switch basemaps or hide the ",
                 "boundaries and distance rings.")
      ),
      leaflet::leafletOutput(ns("map"), height = "100%")
    )
  )
}

map_server <- function(id, data, geo) {
  shiny::moduleServer(id, function(input, output, session) {

    ready <- map_ready(input, "map")

    output$map <- leaflet::renderLeaflet({
      core_geo <- geo[geo$region == REGIONS[1], ]
      west_geo <- geo[geo$region == REGIONS[2], ]

      m <- leaflet::leaflet(options = leaflet::leafletOptions(preferCanvas = TRUE)) |>
        add_basemaps(all = TRUE) |>
        leaflet::setView(lng = UCLA_LON, lat = UCLA_LAT, zoom = 12) |>
        leaflet::addPolygons(data = west_geo, group = "Neighborhoods",
                             color = PAL$accent4, weight = 1.2, opacity = 0.7,
                             fillOpacity = 0.03, label = ~neighborhood,
                             highlightOptions = leaflet::highlightOptions(weight = 2.5, fillOpacity = 0.08)) |>
        leaflet::addPolygons(data = core_geo, group = "Neighborhoods",
                             color = PAL$accent, weight = 2, opacity = 0.9,
                             fillOpacity = 0.05, label = ~paste(neighborhood, "(core)"),
                             highlightOptions = leaflet::highlightOptions(weight = 3.5, fillOpacity = 0.1))

      for (km in DISTANCE_RINGS_KM) {
        m <- m |>
          leaflet::addCircles(lng = UCLA_LON, lat = UCLA_LAT, radius = km * 1000,
                              group = "Distance rings", color = PAL$ink, weight = 1,
                              dashArray = "4 6", fill = FALSE, opacity = 0.6,
                              label = paste(km, "km from UCLA")) |>
          leaflet::addLabelOnlyMarkers(lng = UCLA_LON, lat = UCLA_LAT + km / 111.2,
                                       label = paste(km, "km"), group = "Distance rings",
                                       labelOptions = leaflet::labelOptions(
                                         noHide = TRUE, direction = "top", textOnly = TRUE,
                                         className = "ring-label"))
      }

      m |>
        add_ucla_marker(group = "UCLA") |>
        leaflet::addLayersControl(
          baseGroups = c("Light", "Streets", "Satellite", "Dark"),
          overlayGroups = c("Listings", "Neighborhoods", "Distance rings", "UCLA"),
          position = "topleft",
          options = leaflet::layersControlOptions(collapsed = TRUE)
        ) |>
        leaflet::addScaleBar(position = "bottomleft",
                             options = leaflet::scaleBarOptions(imperial = TRUE)) |>
        leaflet.extras::addFullscreenControl(position = "topleft") |>
        leaflet.extras::addResetMapButton()
    })

    # Color mapping for the current choice.
    color_spec <- shiny::reactive({
      df <- data()
      switch(input$color_by,
        "Nightly price" = {
          pal <- leaflet::colorBin(PRICE_RAMP, domain = c(0, 1e6), bins = PRICE_BINS)
          list(cols = pal(df$price), pal = pal, values = df$price,
               title = "Nightly price", fmt = leaflet::labelFormat(prefix = "$"))
        },
        "Room type" = {
          pal <- leaflet::colorFactor(unname(ROOM_COLORS), levels = names(ROOM_COLORS))
          list(cols = pal(as.character(df$room_type)), pal = pal,
               values = names(ROOM_COLORS), title = "Room type", fmt = leaflet::labelFormat())
        },
        "Distance band" = {
          pal <- leaflet::colorFactor(rev(SEQ_RAMP[c(1, 3, 4, 6, 7)]),
                                      levels = BAND_LEVELS)
          list(cols = pal(as.character(df$distance_band)), pal = pal,
               values = BAND_LEVELS, title = "Distance to UCLA", fmt = leaflet::labelFormat())
        },
        "Guest rating" = {
          pal <- leaflet::colorBin(SEQ_RAMP[c(1, 3, 4, 6, 7)],
                                   domain = c(0, 5), bins = c(0, 4, 4.5, 4.75, 4.9, 5),
                                   na.color = "#C9CDCA")
          list(cols = pal(df$review_scores_rating), pal = pal,
               values = c(df$review_scores_rating, NA), title = "Guest rating<br><small>(gray = no reviews)</small>",
               fmt = leaflet::labelFormat(digits = 2))
        },
        "Host size" = {
          lv <- levels(df$host_type)
          pal <- leaflet::colorFactor(c(PAL$accent2, PAL$accent3, PAL$accent, PAL$ink), levels = lv)
          list(cols = pal(as.character(df$host_type)), pal = pal, values = lv,
               title = "Host's LA listings", fmt = leaflet::labelFormat())
        })
    })

    popup_html <- function(df) {
      rating <- ifelse(is.na(df$review_scores_rating), "No reviews yet",
                       sprintf("Rated %.2f from %s reviews", df$review_scores_rating,
                               fmt_num(df$number_of_reviews)))
      beds <- ifelse(is.na(df$bedrooms), "", sprintf(", %g bedroom%s", df$bedrooms,
                                                    ifelse(df$bedrooms == 1, "", "s")))
      baths <- ifelse(is.na(df$bathrooms), "", sprintf(", %g bath%s", df$bathrooms,
                                                     ifelse(df$bathrooms == 1, "", "s")))
      min_stay <- ifelse(is.na(df$minimum_nights), "Minimum stay unknown",
                         sprintf("Minimum stay %d night%s", df$minimum_nights,
                                 ifelse(df$minimum_nights == 1, "", "s")))
      sprintf(paste0(
        "<div class='map-popup'>",
        "<div class='mp-hood'>%s in %s</div>",
        "<div class='mp-name'>%s</div>",
        "<div class='mp-price'>%s <span>a night</span></div>",
        "<div class='mp-row'>%s, sleeps %d%s%s</div>",
        "<div class='mp-row'>%s</div>",
        "<div class='mp-row'>%s; open %d days in the next year</div>",
        "<div class='mp-row'>%.1f km from UCLA, about %s on foot or %s by bike</div>",
        "<div class='mp-row'>Host: %s%s</div>",
        "<a href='%s' target='_blank' rel='noopener'>View the listing on Airbnb</a>",
        "</div>"),
        html_escape(as.character(df$room_type)), html_escape(as.character(df$neighborhood)),
        html_escape(df$name), fmt_dollar(df$price),
        html_escape(df$property_type), df$accommodates, beds, baths,
        rating, min_stay, df$availability_365,
        df$dist_ucla_km, fmt_minutes(df$walk_min), fmt_minutes(df$bike_min),
        tolower(df$host_type), ifelse(df$host_is_superhost %in% TRUE, ", Superhost", ""),
        df$listing_url)
    }

    # Redraw listings whenever data or display options change.
    shiny::observe({
      shiny::req(ready())
      df <- data()
      spec <- color_spec()
      proxy <- leaflet::leafletProxy("map") |>
        leaflet::clearGroup("Listings") |>
        leaflet::removeControl("legend") |>
        leaflet.extras::clearHeatmap()

      if (!nrow(df)) return()

      if (input$mode == "Heatmap") {
        proxy |>
          leaflet.extras::addHeatmap(data = df, lng = ~longitude, lat = ~latitude,
                                     intensity = 1, blur = 18, max = 0.6, radius = 12,
                                     gradient = SEQ_RAMP[c(2, 4, 5, 6, 7)],
                                     group = "Listings")
        return()
      }

      radius <- if (isTRUE(input$size_by_guests)) {
        input$radius * sqrt(pmin(df$accommodates, 16) / 3)
      } else input$radius

      proxy |>
        leaflet::addCircleMarkers(
          data = df, lng = ~longitude, lat = ~latitude, radius = radius,
          stroke = TRUE, color = PAL$ink, weight = 0.5, opacity = 0.35,
          fillColor = spec$cols, fillOpacity = 0.85,
          popup = popup_html(df),
          label = sprintf("%s, %s", fmt_dollar(df$price), df$neighborhood),
          group = "Listings",
          clusterOptions = if (input$mode == "Clusters")
            leaflet::markerClusterOptions(showCoverageOnHover = FALSE, maxClusterRadius = 45)
        ) |>
        leaflet::addLegend("bottomright", pal = spec$pal, values = spec$values,
                           title = spec$title, labFormat = spec$fmt, opacity = 0.9,
                           layerId = "legend")
    })

    shiny::observeEvent(input$zoom, {
      df <- data()
      shiny::req(nrow(df) > 0)
      leaflet::leafletProxy("map") |>
        leaflet::fitBounds(min(df$longitude), min(df$latitude),
                           max(df$longitude), max(df$latitude))
    })

    output$in_view <- shiny::renderUI({
      df <- data()
      b <- input$map_bounds
      if (!is.null(b)) {
        df <- df[df$latitude >= b$south & df$latitude <= b$north &
                 df$longitude >= b$west & df$longitude <= b$east, ]
      }
      if (!nrow(df)) return(shiny::p(class = "small text-muted", "No listings in view."))
      shiny::div(class = "in-view",
        shiny::div(shiny::span(class = "iv-n", fmt_num(nrow(df))), " listings"),
        shiny::div(shiny::span(class = "iv-n", fmt_dollar(median(df$price))), " median / night"),
        shiny::div(shiny::span(class = "iv-n", fmt_pct(mean(df$room_type == "Entire home/apt"))), " entire homes")
      )
    })
  })
}
