# =============================================================================
#  mod_market.R: hosts, concentration and housing-market indicators
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

# Neighborhoods that are separate cities (not City of Los Angeles) and
# therefore not covered by LA's Home-Sharing registration system.
OTHER_CITIES <- c("Santa Monica", "Beverly Hills", "Culver City")

market_ui <- function(id) {
  ns <- shiny::NS(id)
  shiny::tagList(
    page_intro("Hosts and the housing market",
               "Short-term rentals are most likely to take homes off the long-term market when they are whole units, rented most of the year, and run by commercial operators with many listings. This page tracks those signals."),
    figure_row(class = "figure-row-notes",
      kpi_box("of entire homes are open 180 days a year or more", shiny::textOutput(ns("k_fulltime")), "house-lock",
              caption = "A rough proxy for homes used mainly as rentals."),
      kpi_box("of listings belong to hosts with more than 20", shiny::textOutput(ns("k_commercial")), "buildings",
              caption = "Hosts this large are usually property managers."),
      kpi_box("Gini coefficient of listings per host", shiny::textOutput(ns("k_gini")), "bar-chart-steps",
              caption = "0 means every host has one listing; 1 means one host has them all."),
      kpi_box("of City of LA listings show a registration number", shiny::textOutput(ns("k_reg")), "patch-check",
              caption = "Short stays there need a Home-Sharing registration. Santa Monica, Beverly Hills and Culver City are left out.")
    ),
    bslib::layout_columns(
      col_widths = c(5, 7), fill = FALSE,
      bslib::card(
        full_screen = TRUE,
        card_title("How concentrated is hosting?",
                   "Lorenz curve: hosts sorted from fewest to most listings. The further the curve bows below the diagonal, the more listings are held by a few large operators."),
        plotly::plotlyOutput(ns("lorenz"), height = "340px")
      ),
      bslib::card(
        full_screen = TRUE,
        card_title("Largest operators in the filtered area",
                   "Host IDs are replaced with ranks. Bars show listings in the filtered area, colored by room type."),
        plotly::plotlyOutput(ns("top_hosts"), height = "340px")
      )
    ),
    bslib::layout_columns(
      col_widths = c(6, 6), fill = FALSE,
      bslib::card(
        full_screen = TRUE,
        card_title("Minimum stay required",
                   "LA's Home-Sharing rules apply to stays under 30 nights, so many hosts set a 30-night minimum. Those listings work more like furnished monthly rentals."),
        plotly::plotlyOutput(ns("min_nights"), height = "320px")
      ),
      bslib::card(
        full_screen = TRUE,
        card_title("Registration status (City of LA neighborhoods)",
                   "What hosts display in the license field. 'None shown' is not proof of a violation: 30+ night rentals and some property types are exempt."),
        plotly::plotlyOutput(ns("license"), height = "320px")
      )
    ),
    bslib::layout_columns(
      col_widths = c(6, 6), fill = FALSE,
      bslib::card(
        full_screen = TRUE,
        card_title("Estimated annual revenue",
                   "Inside Airbnb's modeled revenue for the past year (nightly price x estimated booked nights). Listings with no recent reviews are estimated at $0."),
        plotly::plotlyOutput(ns("revenue"), height = "320px")
      ),
      bslib::card(
        full_screen = TRUE,
        card_title("Year-round whole-home rentals by neighborhood",
                   "Count of entire homes open 180+ days a year. Each one is a unit that could otherwise house a long-term tenant."),
        plotly::plotlyOutput(ns("fulltime_hood"), height = "320px")
      )
    ),
    callout(type = "note",
            shiny::HTML("<b>Reading these numbers.</b> Availability is days <em>open</em> on the calendar, not nights booked, and hosts can block dates for many reasons. Revenue and occupancy are Inside Airbnb estimates. Use these indicators to compare places, not as exact counts of lost housing."))
  )
}

gini <- function(x) {
  x <- sort(x); n <- length(x)
  if (n < 2 || sum(x) == 0) return(NA_real_)
  (2 * sum(seq_len(n) * x) / (n * sum(x))) - (n + 1) / n
}

market_server <- function(id, data) {
  shiny::moduleServer(id, function(input, output, session) {

    fulltime <- function(df) df$room_type == "Entire home/apt" & df$availability_365 >= 180

    output$k_fulltime <- shiny::renderText({ df <- data(); if (!nrow(df)) "-" else
      sprintf("%s (%s)", fmt_num(sum(fulltime(df))), fmt_pct(mean(fulltime(df)))) })
    output$k_commercial <- shiny::renderText({ df <- data(); if (!nrow(df)) "-" else
      fmt_pct(mean(df$calculated_host_listings_count > 20)) })
    output$k_gini <- shiny::renderText({ df <- data(); if (!nrow(df)) "-" else
      fmt_num(gini(as.numeric(table(df$host_id))), 2) })
    output$k_reg <- shiny::renderText({
      df <- data()
      d <- df[!(df$neighborhood %in% OTHER_CITIES) &
              !is.na(df$minimum_nights) & df$minimum_nights < 30, ]
      if (!nrow(d)) "-" else fmt_pct(mean(d$license_status == "Registration number shown"))
    })

    output$lorenz <- plotly::renderPlotly({
      df <- data(); if (nrow(df) < 2) return(empty_plotly())
      counts <- sort(as.numeric(table(df$host_id)))
      x <- c(0, seq_along(counts) / length(counts))
      y <- c(0, cumsum(counts) / sum(counts))
      top_share <- 1 - stats::approx(x, y, xout = 0.9)$y
      plotly::plot_ly() |>
        plotly::add_lines(x = c(0, 1), y = c(0, 1), name = "Perfect equality",
                          line = list(color = "#B5BCB8", dash = "dot")) |>
        plotly::add_lines(x = x, y = y, name = "Actual", fill = "tonexty",
                          fillcolor = "rgba(46,74,98,0.08)",
                          line = list(color = PAL$accent, width = 3),
                          hovertemplate = "Bottom %{x:.0%} of hosts<br>hold %{y:.0%} of listings<extra></extra>") |>
        style_plotly(xlab = "Share of hosts", ylab = "Share of listings") |>
        plotly::layout(xaxis = list(tickformat = ".0%"), yaxis = list(tickformat = ".0%"),
                       annotations = list(list(x = 0.35, y = 0.85, showarrow = FALSE,
                                               text = sprintf("Top 10%% of hosts hold<br><b>%s</b> of listings", fmt_pct(top_share)),
                                               font = list(size = 13, color = PAL$ink))))
    })

    output$top_hosts <- plotly::renderPlotly({
      df <- data(); if (!nrow(df)) return(empty_plotly())
      top <- names(utils::head(sort(table(df$host_id), decreasing = TRUE), 15))
      d <- df[df$host_id %in% top, ]
      lab <- stats::setNames(paste("Host", seq_along(top)), top)
      d$host <- factor(lab[d$host_id], levels = rev(lab))
      tab <- as.data.frame(table(host = d$host, room_type = d$room_type))
      tab <- tab[tab$Freq > 0, ]
      plotly::plot_ly(tab, y = ~host, x = ~Freq, color = ~room_type, colors = ROOM_COLORS,
                      type = "bar", orientation = "h",
                      hovertemplate = "%{y}: %{x} listings<extra>%{fullData.name}</extra>") |>
        plotly::layout(barmode = "stack", yaxis = list(dtick = 1)) |>
        style_plotly(xlab = "Listings in filtered area")
    })

    output$min_nights <- plotly::renderPlotly({
      df <- data(); df <- df[!is.na(df$minimum_nights), ]
      if (!nrow(df)) return(empty_plotly())
      lv <- c("1 night", "2-6 nights", "7-29 nights", "30 nights", "31-89 nights", "90+ nights")
      b <- cut(df$minimum_nights, c(0, 1, 6, 29, 30, 89, Inf), labels = lv)
      tab <- as.data.frame(table(band = b))
      cols <- ifelse(tab$band %in% lv[1:3], PAL$accent, PAL$accent2)
      plotly::plot_ly(tab, x = ~band, y = ~Freq, type = "bar", marker = list(color = cols),
                      hovertemplate = "%{x}: %{y} listings<extra></extra>") |>
        style_plotly(xlab = "Minimum stay", ylab = "Listings", legend = FALSE) |>
        plotly::layout(annotations = list(
          list(x = 1, y = 1.05, xref = "x", yref = "paper", text = "Short-stay", showarrow = FALSE,
               font = list(color = PAL$accent)),
          list(x = 4, y = 1.05, xref = "x", yref = "paper", text = "Monthly+", showarrow = FALSE,
               font = list(color = PAL$accent2))))
    })

    output$license <- plotly::renderPlotly({
      df <- data()
      d <- df[!(df$neighborhood %in% OTHER_CITIES), ]
      if (!nrow(d)) return(empty_plotly("Select at least one City of LA neighborhood."))
      lv <- c("Registration number shown", "Exempt", "Pending", "None shown")
      tab <- as.data.frame(prop.table(table(droplevels(d$neighborhood),
                                            factor(d$license_status, levels = lv)), 1))
      names(tab) <- c("neighborhood", "status", "share")
      plotly::plot_ly(tab, y = ~neighborhood, x = ~share, color = ~status,
                      colors = c(PAL$accent, PAL$accent3, PAL$accent5, "#DCDFDB"),
                      type = "bar", orientation = "h",
                      hovertemplate = "%{y}<br>%{x:.0%}<extra>%{fullData.name}</extra>") |>
        style_plotly(xlab = "Share of listings") |>
        plotly::layout(barmode = "stack", xaxis = list(tickformat = ".0%"),
                       yaxis = list(dtick = 1))
    })

    output$revenue <- plotly::renderPlotly({
      df <- data(); df <- df[!is.na(df$estimated_revenue_l365d) & df$estimated_revenue_l365d > 0, ]
      if (!nrow(df)) return(empty_plotly("No revenue estimates for these listings."))
      plotly::plot_ly(df, x = ~room_type, y = ~estimated_revenue_l365d, color = ~room_type,
                      colors = ROOM_COLORS, type = "box", boxpoints = FALSE) |>
        style_plotly(ylab = "Estimated revenue, past 12 months (USD, log)", legend = FALSE) |>
        plotly::layout(yaxis = list(type = "log", tickvals = c(1e3, 3e3, 1e4, 3e4, 1e5, 3e5, 1e6),
                                    ticktext = c("$1k", "$3k", "$10k", "$30k", "$100k", "$300k", "$1M"),
                                    title = list(text = "Estimated revenue, past 12 months (log scale)")))
    })

    output$fulltime_hood <- plotly::renderPlotly({
      df <- data(); d <- df[fulltime(df), ]
      if (!nrow(d)) return(empty_plotly("No year-round whole-home listings in the filtered set."))
      tab <- as.data.frame(table(neighborhood = droplevels(d$neighborhood)))
      tab <- tab[order(tab$Freq), ]
      tab$neighborhood <- factor(tab$neighborhood, levels = tab$neighborhood)
      cols <- ifelse(tab$neighborhood %in% CORE_HOODS, PAL$accent, PAL$accent4)
      plotly::plot_ly(tab, y = ~neighborhood, x = ~Freq, type = "bar", orientation = "h",
                      marker = list(color = cols), text = ~Freq, textposition = "outside",
                      cliponaxis = FALSE,
                      hovertemplate = "%{y}: %{x} homes<extra></extra>") |>
        style_plotly(xlab = "Entire homes open 180+ days/yr", legend = FALSE)
    })
  })
}
