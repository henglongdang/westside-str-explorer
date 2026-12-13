# =============================================================================
#  ui_components.R: small reusable UI building blocks
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

#' A single figure: the number, with a plain-language label underneath.
#'
#' @param title   Label, sentence case.
#' @param value   A string or an output tag (e.g. textOutput()).
#' @param icon    Unused; kept so existing calls stay valid.
#' @param theme   "light" or "dark" ("dark" marks the headline figure).
#' @param caption Optional secondary line.
kpi_box <- function(title, value, icon = NULL, theme = c("light", "dark"), caption = NULL) {
  theme <- match.arg(theme)
  shiny::div(
    class = paste("figure", if (theme == "dark") "figure-lead"),
    shiny::div(class = "figure-value", value),
    shiny::div(class = "figure-label", title),
    if (!is.null(caption)) shiny::div(class = "figure-note", caption)
  )
}

#' A horizontal row of figures separated by thin rules.
figure_row <- function(..., class = NULL) {
  shiny::div(class = paste("figure-row", class), ...)
}

#' Panel header: a title and, optionally, one line saying how to read it.
card_title <- function(title, tip = NULL) {
  bslib::card_header(
    shiny::div(class = "panel-title", title),
    if (!is.null(tip)) shiny::div(class = "panel-desc", tip)
  )
}

#' Kept for compatibility; descriptions now sit under panel titles.
info_tip <- function(text) NULL

#' Page heading with a short standfirst.
page_intro <- function(title, ...) {
  shiny::div(
    class = "page-intro",
    shiny::h2(title),
    shiny::p(class = "standfirst", ...)
  )
}

#' A quiet note set off by a rule (methodology caveats, empty states).
callout <- function(..., type = c("note", "insight", "caution"), icon = NULL) {
  type <- match.arg(type)
  shiny::div(class = paste("note", paste0("note-", type)), ...)
}

`%||%` <- function(a, b) if (is.null(a)) b else a

#' Overview opening: a plain statement of the finding beside a dot map of
#' every listing.
hero_banner <- function(map_output) {
  shiny::div(
    class = "lede",
    shiny::div(
      class = "lede-text",
      shiny::h1("More than 5,000 Airbnb listings operate within 15 km of UCLA, and most of them are entire homes."),
      shiny::p(
        class = "lede-dek",
        "Westwood, Sawtelle, Palms, Brentwood and Santa Monica house tens of ",
        "thousands of students, university staff and long-time residents. This ",
        "explorer maps every active Airbnb listing across 17 Westside ",
        "neighborhoods and shows where they cluster, what they charge, who ",
        "runs them and how prices change with distance from campus."
      ),
      shiny::div(
        class = "lede-actions",
        shiny::actionLink("go_map", "Explore the map", class = "btn btn-primary"),
        shiny::actionLink("go_finder", "Find a place to stay", class = "btn btn-outline-secondary"),
        shiny::actionLink("go_guide", "How this works", class = "lede-link")
      ),
      shiny::p(class = "lede-source",
               "Inside Airbnb, Los Angeles snapshot of September 14, 2026.")
    ),
    shiny::div(class = "lede-map", map_output,
               shiny::div(class = "lede-map-caption",
                          "Each dot is one listing in the current selection. The ringed point is UCLA."))
  )
}

#' Footer used on every page.
app_footer <- function(meta) {
  shiny::tags$footer(
    class = "app-footer",
    shiny::span(sprintf("%s, version %s", APP_TITLE, APP_VERSION)),
    shiny::span(sprintf("Data from Inside Airbnb, Los Angeles, %s (CC BY 4.0)",
                        fmt_date_us(meta$snapshot_date))),
    shiny::span(sprintf("© 2026 %s. All rights reserved.", APP_AUTHOR))
  )
}
