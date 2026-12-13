# =============================================================================
#  Westside STR Explorer
#  An interactive look at short-term rentals in the neighborhoods around UCLA.
#
#  Run locally:   shiny::runApp("app")        (from the project root)
#  Deploy:        source("deploy/deploy.R")   (see docs/DEPLOYMENT.md)
#
#  Files in R/ are sourced automatically by Shiny before this file runs.
#
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

library(shiny)
library(bslib)
library(leaflet)
library(leaflet.extras)
library(plotly)
library(DT)
library(sf)

# -- Data (loaded once per R process, shared by all sessions) -------------------

listings  <- load_listings()
geo       <- load_geo()
meta      <- load_metadata()
estimator <- fit_estimator(listings)

with_footer <- function(...) tagList(..., app_footer(meta))

FILTER_PAGES <- c("overview", "map", "neighborhoods", "prices", "market")

# -- UI --------------------------------------------------------------------------

ui <- page_navbar(
  id = "nav",
  title = tags$span(
    class = "brand",
    tags$img(src = "img/logo.svg", alt = "", width = 18, height = 18),
    tags$span(class = "brand-name", APP_TITLE)
  ),
  window_title = paste(APP_TITLE, "|", APP_SUBTITLE),
  theme = app_theme(),
  fillable = c("map"),
  header = tags$head(
    tags$link(rel = "stylesheet", href = "styles.css"),
    tags$link(rel = "icon", type = "image/svg+xml", href = "img/logo.svg"),
    tags$meta(name = "description",
              content = "Interactive explorer of Airbnb short-term rentals in the neighborhoods around UCLA: map, neighborhood comparison, price analysis, estimator and rental finder."),
    tags$meta(name = "author", content = APP_AUTHOR)
  ),
  sidebar = sidebar(
    id = "filters", width = 290, open = "desktop", title = "Filters",
    filters_ui("filters", listings)
  ),

  nav_panel("Overview", value = "overview",
            with_footer(overview_ui("overview"))),
  nav_panel("Map", value = "map",
            map_ui("map")),
  nav_panel("Neighborhoods", value = "neighborhoods",
            with_footer(neighborhoods_ui("hoods"))),
  nav_panel("Prices", value = "prices",
            with_footer(prices_ui("prices"))),
  nav_panel("Market & hosts", value = "market",
            with_footer(market_ui("market"))),
  nav_panel("Estimator", value = "estimator",
            with_footer(estimator_ui("estimator", estimator))),
  nav_panel("Finder", value = "finder",
            with_footer(finder_ui("finder"))),
  nav_spacer(),
  nav_menu(
    "About", align = "right",
    nav_panel("How to use", value = "guide", with_footer(guide_ui("guide"))),
    nav_panel("Data & methods", value = "methods", with_footer(methods_ui("methods", meta))),
    nav_panel("About the project", value = "about", with_footer(about_ui("about", meta))),
    nav_item(tags$a("Full documentation", href = DOCS_URL, target = "_blank", rel = "noopener", class = "dropdown-item"))
  )
)

# -- Server ----------------------------------------------------------------------

server <- function(input, output, session) {

  filtered <- filters_server("filters", listings)

  overview_server("overview", filtered)
  map_server("map", filtered, geo)
  neighborhoods_server("hoods", filtered, geo)
  prices_server("prices", filtered)
  market_server("market", filtered)
  estimator_server("estimator", listings, geo, estimator)
  finder_server("finder", listings)
  methods_server("methods", filtered)

  # The filter sidebar only matters on pages that use it.
  observeEvent(input$nav, {
    toggle_sidebar("filters", open = input$nav %in% FILTER_PAGES)
  }, ignoreInit = TRUE)

  # Hero buttons on the overview page.
  observeEvent(input$go_map,    nav_select("nav", "map"))
  observeEvent(input$go_finder, nav_select("nav", "finder"))
  observeEvent(input$go_guide,  nav_select("nav", "guide"))
}

shinyApp(ui, server)
