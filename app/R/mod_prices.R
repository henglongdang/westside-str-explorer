# =============================================================================
#  mod_prices.R: price distributions and statistical tests
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

prices_ui <- function(id) {
  ns <- shiny::NS(id)
  shiny::tagList(
    page_intro("Prices and what drives them",
               "Explore how nightly prices are distributed, then see which factors (guest capacity, room type, distance to campus, neighborhood) still matter once the others are held constant. Every test reruns when you change the sidebar filters."),
    bslib::layout_columns(
      col_widths = c(6, 6), fill = FALSE,
      bslib::card(
        full_screen = TRUE,
        bslib::card_header(
          class = "d-flex justify-content-between align-items-center",
          shiny::div(class = "panel-title", "Price distribution"),
          bslib::input_switch(ns("log_hist"), "Log scale", value = TRUE)
        ),
        plotly::plotlyOutput(ns("hist"), height = "340px")
      ),
      bslib::card(
        full_screen = TRUE,
        card_title("Price vs. guests accommodated",
                   "Each point is a listing, jittered slightly so overlapping points show. The dark line is the overall linear trend."),
        plotly::plotlyOutput(ns("guests"), height = "340px")
      )
    ),
    bslib::layout_columns(
      col_widths = c(7, 5), fill = FALSE,
      bslib::card(
        full_screen = TRUE,
        card_title("Price vs. distance to UCLA",
                   "Points are colored by region. The lines are smoothed (LOWESS) trends for each region."),
        plotly::plotlyOutput(ns("dist"), height = "360px")
      ),
      bslib::card(
        card_title("Plain-English summary"),
        shiny::uiOutput(ns("interpretation"))
      )
    ),
    bslib::layout_columns(
      col_widths = c(7, 5), fill = FALSE,
      bslib::card(
        full_screen = TRUE,
        bslib::card_header(
          class = "d-flex justify-content-between align-items-center flex-wrap gap-2",
          shiny::div(class = "panel-title", "Regression: what moves the price?"),
          shiny::radioButtons(ns("model_type"), NULL, inline = TRUE,
                              choices = c("Log price (% effects)" = "log",
                                          "Price in dollars" = "lin"))
        ),
        plotly::plotlyOutput(ns("coef_plot"), height = "360px"),
        bslib::card_footer(class = "small text-muted",
          "Bars show each factor's estimated effect with a 95% confidence interval, holding the others constant. ",
          "Room types are compared with Entire home/apt; neighborhoods are compared with Westwood.")
      ),
      bslib::card(
        card_title("Hypothesis tests"),
        shiny::uiOutput(ns("tests"))
      )
    ),
    bslib::accordion(
      open = FALSE,
      bslib::accordion_panel(
        "Full R output",
        bslib::layout_columns(
          col_widths = c(6, 6),
          shiny::div(shiny::h6("Correlation: price vs. distance"),
                     shiny::verbatimTextOutput(ns("cor_out")),
                     shiny::h6("Kruskal-Wallis: price by room type"),
                     shiny::verbatimTextOutput(ns("kw_room_out")),
                     shiny::h6("Kruskal-Wallis: price by neighborhood"),
                     shiny::verbatimTextOutput(ns("kw_hood_out"))),
          shiny::div(shiny::h6("Linear model summary"),
                     shiny::verbatimTextOutput(ns("lm_out")))
        )
      )
    )
  )
}

#' Fit the price model on the filtered data, dropping terms with one level.
fit_price_model <- function(df, type = c("log", "lin")) {
  type <- match.arg(type)
  if (nrow(df) < 20) return(NULL)
  df$room_type <- stats::relevel(droplevels(df$room_type), ref = levels(droplevels(df$room_type))[1])
  df$neighborhood <- droplevels(df$neighborhood)
  if ("Westwood" %in% levels(df$neighborhood))
    df$neighborhood <- stats::relevel(df$neighborhood, ref = "Westwood")
  terms <- c("accommodates", "dist_ucla_km")
  if (nlevels(df$room_type) > 1) terms <- c(terms, "room_type")
  if (nlevels(df$neighborhood) > 1) terms <- c(terms, "neighborhood")
  lhs <- if (type == "log") "log(price)" else "price"
  stats::lm(stats::as.formula(paste(lhs, "~", paste(terms, collapse = " + "))), data = df)
}

prices_server <- function(id, data) {
  shiny::moduleServer(id, function(input, output, session) {

    enough <- function(df, n = 5) nrow(df) >= n

    output$hist <- plotly::renderPlotly({
      df <- data(); if (!nrow(df)) return(empty_plotly())
      p <- plotly::plot_ly(alpha = 0.7)
      for (rt in levels(droplevels(df$room_type))) {
        v <- df$price[df$room_type == rt]
        p <- p |> plotly::add_histogram(
          x = if (isTRUE(input$log_hist)) log10(v) else v, name = rt,
          marker = list(color = ROOM_COLORS[[rt]], line = list(color = "#fff", width = 0.5)),
          nbinsx = 50,
          hovertemplate = "%{y} listings<extra>%{fullData.name}</extra>")
      }
      p <- p |> plotly::layout(barmode = "overlay") |>
        style_plotly(xlab = "Nightly price (USD)", ylab = "Listings")
      if (isTRUE(input$log_hist)) {
        ticks <- c(50, 100, 200, 500, 1000, 2000, 5000)
        p <- p |> plotly::layout(xaxis = list(tickvals = log10(ticks),
                                              ticktext = paste0("$", format(ticks, big.mark = ",", trim = TRUE))))
      } else {
        p <- p |> plotly::layout(xaxis = list(tickprefix = "$"))
      }
      p
    })

    output$guests <- plotly::renderPlotly({
      df <- data(); if (!enough(df, 2)) return(empty_plotly())
      set.seed(1)
      df$jx <- df$accommodates + stats::runif(nrow(df), -0.25, 0.25)
      fit <- stats::lm(price ~ accommodates, data = df)
      xs <- seq(min(df$accommodates), max(df$accommodates), length.out = 50)
      plotly::plot_ly(df, x = ~jx, y = ~price, color = ~room_type, colors = ROOM_COLORS,
                      type = "scattergl", mode = "markers",
                      marker = list(size = 5, opacity = 0.5),
                      text = ~paste0(neighborhood, "<br>Sleeps ", accommodates, "<br>$", round(price)),
                      hoverinfo = "text") |>
        plotly::add_lines(x = xs, y = stats::predict(fit, data.frame(accommodates = xs)),
                          color = I(PAL$ink), name = "Linear trend", inherit = FALSE,
                          line = list(width = 2.5)) |>
        style_plotly(xlab = "Guests accommodated", ylab = "Nightly price (USD)") |>
        plotly::layout(yaxis = list(tickprefix = "$"))
    })

    output$dist <- plotly::renderPlotly({
      df <- data(); if (!enough(df, 2)) return(empty_plotly())
      p <- plotly::plot_ly(df, x = ~dist_ucla_km, y = ~price, color = ~region, colors = REGION_COLORS,
                           type = "scattergl", mode = "markers",
                           marker = list(size = 5, opacity = 0.35),
                           text = ~paste0(neighborhood, "<br>", room_type, "<br>$", round(price),
                                          "<br>", round(dist_ucla_km, 1), " km"),
                           hoverinfo = "text")
      for (rg in levels(droplevels(df$region))) {
        d <- df[df$region == rg, ]
        if (nrow(d) < 10) next
        lw <- stats::lowess(d$dist_ucla_km, d$price, f = 0.5)
        p <- p |> plotly::add_lines(x = lw$x, y = lw$y, name = paste(rg, "trend"),
                                    line = list(color = REGION_COLORS[[rg]], width = 3),
                                    inherit = FALSE)
      }
      p |> style_plotly(xlab = "Distance to UCLA (km)", ylab = "Nightly price (USD)") |>
        plotly::layout(yaxis = log_price_axis("Nightly price (USD, log scale)"))
    })

    model <- shiny::reactive(fit_price_model(data(), input$model_type))

    output$coef_plot <- plotly::renderPlotly({
      m <- model()
      if (is.null(m)) return(empty_plotly("At least 20 listings are needed to fit the model."))
      ci <- suppressWarnings(stats::confint(m))
      est <- stats::coef(m)
      keep <- names(est) != "(Intercept)" & !is.na(est)
      d <- data.frame(term = names(est)[keep], est = est[keep],
                      lo = ci[keep, 1], hi = ci[keep, 2])
      pretty <- function(t) {
        t <- sub("^room_type", "Room: ", t)
        t <- sub("^neighborhood", "Area: ", t)
        t <- sub("^accommodates$", "+1 guest", t)
        sub("^dist_ucla_km$", "+1 km from UCLA", t)
      }
      d$term <- pretty(d$term)
      if (input$model_type == "log") {
        d[, c("est", "lo", "hi")] <- (exp(d[, c("est", "lo", "hi")]) - 1)
        xfmt <- list(tickformat = "+.0%", title = "Change in nightly price")
        hov <- "%{y}: %{x:+.1%}<extra></extra>"
      } else {
        xfmt <- list(tickprefix = "$", title = "Change in nightly price (USD)")
        hov <- "%{y}: %{x:$,.0f}<extra></extra>"
      }
      d <- d[order(d$est), ]
      d$term <- factor(d$term, levels = d$term)
      d$sig <- ifelse(d$lo > 0 | d$hi < 0, "Significant (95%)", "Not significant")
      plotly::plot_ly(d, y = ~term, x = ~est, type = "scatter", mode = "markers",
                      color = ~sig, colors = c("Significant (95%)" = PAL$accent, "Not significant" = "#B5BCB8"),
                      marker = list(size = 9),
                      error_x = list(type = "data", symmetric = FALSE,
                                     array = d$hi - d$est, arrayminus = d$est - d$lo,
                                     color = "#B5BCB8", thickness = 1.2),
                      hovertemplate = hov) |>
        style_plotly(ylab = NULL) |>
        plotly::layout(xaxis = xfmt,
                       shapes = list(list(type = "line", x0 = 0, x1 = 0, y0 = -0.5,
                                          y1 = nrow(d) - 0.5, line = list(color = PAL$ink, dash = "dot"))))
    })

    tests <- shiny::reactive({
      df <- data()
      out <- list()
      if (nrow(df) >= 3 && stats::sd(df$price) > 0 && stats::sd(df$dist_ucla_km) > 0) {
        out$pearson  <- stats::cor.test(df$price, df$dist_ucla_km)
        out$spearman <- suppressWarnings(stats::cor.test(df$price, df$dist_ucla_km, method = "spearman"))
      }
      if (length(unique(df$room_type)) >= 2) out$kw_room <- stats::kruskal.test(price ~ room_type, data = df)
      if (length(unique(df$neighborhood)) >= 2) out$kw_hood <- stats::kruskal.test(price ~ neighborhood, data = df)
      out
    })

    test_row <- function(title, stat, p, verdict) {
      shiny::div(class = "test-row",
        shiny::div(class = "test-title", title),
        shiny::div(class = "test-stat", stat, shiny::span(class = "test-p", fmt_p(p))),
        shiny::div(class = paste("test-verdict", if (p < 0.05) "sig" else "nonsig"), verdict))
    }

    output$tests <- shiny::renderUI({
      t <- tests()
      if (!length(t)) return(callout("Not enough variation in the filtered listings to run tests.", type = "caution"))
      shiny::tagList(
        if (!is.null(t$spearman)) test_row(
          "Price vs. distance (Spearman rank correlation)",
          sprintf("rho = %.3f  ", t$spearman$estimate), t$spearman$p.value,
          if (t$spearman$p.value < 0.05)
            sprintf("Prices tend to %s with distance from campus.",
                    if (t$spearman$estimate < 0) "fall" else "rise")
          else "No reliable link between price and distance."),
        if (!is.null(t$pearson)) test_row(
          "Price vs. distance (Pearson correlation)",
          sprintf("r = %.3f  ", t$pearson$estimate), t$pearson$p.value,
          "Pearson is sensitive to very expensive listings; Spearman is more robust."),
        if (!is.null(t$kw_room)) test_row(
          "Price by room type (Kruskal-Wallis)",
          sprintf("H = %.1f, df = %d  ", t$kw_room$statistic, t$kw_room$parameter), t$kw_room$p.value,
          if (t$kw_room$p.value < 0.05) "Room types have different typical prices." else "No clear price difference between room types."),
        if (!is.null(t$kw_hood)) test_row(
          "Price by neighborhood (Kruskal-Wallis)",
          sprintf("H = %.1f, df = %d  ", t$kw_hood$statistic, t$kw_hood$parameter), t$kw_hood$p.value,
          if (t$kw_hood$p.value < 0.05) "Neighborhoods have different typical prices." else "No clear price difference between neighborhoods.")
      )
    })

    output$interpretation <- shiny::renderUI({
      df <- data()
      m <- fit_price_model(df, "log")
      t <- tests()
      if (is.null(m) || is.null(t$spearman))
        return(callout("Widen the filters to at least 20 listings for a summary.", type = "caution"))
      co <- stats::coef(m)
      guest_pct <- (exp(co[["accommodates"]]) - 1)
      dist_pct  <- (exp(co[["dist_ucla_km"]]) - 1)
      r2 <- summary(m)$r.squared
      shiny::tagList(
        shiny::p(shiny::HTML(sprintf(
          "Across <b>%s</b> listings the median price is <b>%s</b> a night, and the middle half fall between %s and %s.",
          fmt_num(nrow(df)), fmt_dollar(median(df$price)),
          fmt_dollar(stats::quantile(df$price, 0.25)), fmt_dollar(stats::quantile(df$price, 0.75))))),
        shiny::p(shiny::HTML(sprintf(
          "Holding room type, neighborhood and distance constant, each extra guest a listing sleeps adds about <b>%s</b> to the nightly price.",
          fmt_pct(guest_pct, 1)))),
        shiny::p(shiny::HTML(sprintf(
          "Within a neighborhood, each extra kilometer from campus changes price by about <b>%s</b>%s.",
          sub("^([0-9])", "+\\1", fmt_pct(dist_pct, 1)),
          if (summary(m)$coefficients["dist_ucla_km", 4] < 0.05) "" else " (not statistically significant)"))),
        shiny::p(shiny::HTML(sprintf(
          "Together these factors explain <b>%s</b> of the variation in (log) price. The rest comes from things the data does not capture, such as views, amenities, renovation quality and host strategy.",
          fmt_pct(r2)))),
        callout(type = "note",
                "Correlation is not causation. Neighborhoods closer to campus also differ in housing stock, beach access and zoning, so distance effects should be read as associations.")
      )
    })

    output$cor_out <- shiny::renderPrint({ t <- tests(); if (is.null(t$pearson)) cat("Not enough data.") else { print(t$pearson); print(t$spearman) } })
    output$kw_room_out <- shiny::renderPrint({ t <- tests(); if (is.null(t$kw_room)) cat("Select at least two room types.") else print(t$kw_room) })
    output$kw_hood_out <- shiny::renderPrint({ t <- tests(); if (is.null(t$kw_hood)) cat("Select at least two neighborhoods.") else print(t$kw_hood) })
    output$lm_out <- shiny::renderPrint({ m <- model(); if (is.null(m)) cat("Need at least 20 listings.") else print(summary(m)) })
  })
}
