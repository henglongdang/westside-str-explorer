# =============================================================================
#  theme.R: bslib theme and shared chart styling
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

FONT_FAMILY <- "Public Sans"

app_theme <- function() {
  bslib::bs_theme(
    version      = 5,
    bg           = PAL$paper,
    fg           = PAL$ink,
    primary      = PAL$accent,
    secondary    = PAL$muted,
    success      = PAL$accent2,
    info         = PAL$accent4,
    warning      = PAL$accent3,
    base_font    = bslib::font_google(FONT_FAMILY, wght = c(400, 500, 600, 700)),
    heading_font = bslib::font_google(FONT_FAMILY, wght = c(600, 700)),
    "border-radius"     = "6px",
    "border-radius-sm"  = "4px",
    "border-radius-lg"  = "8px",
    "card-border-color" = PAL$line,
    "card-cap-bg"       = "transparent",
    "navbar-bg"         = "#FFFFFF",
    "font-size-base"    = "0.9375rem",
    "headings-font-weight" = 650,
    "link-color"        = PAL$accent,
    "box-shadow"        = "none"
  )
}

# -- plotly helpers -------------------------------------------------------------

#' Apply the house style to a plotly figure.
style_plotly <- function(p, xlab = NULL, ylab = NULL, legend = TRUE,
                         hovermode = "closest") {
  axis <- function(title) list(
    title = list(text = if (is.null(title)) "" else title,
                 font = list(size = 12, color = PAL$muted)),
    gridcolor = "#E8EAE7", zeroline = FALSE, linecolor = PAL$line,
    tickfont = list(color = PAL$muted, size = 11), automargin = TRUE)
  p |>
    plotly::layout(
      font   = list(family = paste0(FONT_FAMILY, ", sans-serif"), color = PAL$ink, size = 12),
      paper_bgcolor = "rgba(0,0,0,0)",
      plot_bgcolor  = "rgba(0,0,0,0)",
      xaxis = axis(xlab),
      yaxis = axis(ylab),
      showlegend = legend,
      legend = list(orientation = "h", x = 0, y = 1.02, yanchor = "bottom",
                    font = list(size = 11, color = PAL$muted)),
      hovermode = hovermode,
      hoverlabel = list(bgcolor = PAL$ink, bordercolor = PAL$ink,
                        font = list(color = "#FFFFFF", family = paste0(FONT_FAMILY, ", sans-serif"))),
      margin = list(l = 10, r = 10, t = if (legend) 36 else 8, b = 8)
    ) |>
    plotly::config(displayModeBar = FALSE)
}

#' Dollar tick marks for log-scale price axes.
LOG_PRICE_TICKS <- c(50, 100, 200, 500, 1000, 2000, 5000)
log_price_axis <- function(title = NULL) {
  list(type = "log", tickvals = LOG_PRICE_TICKS,
       ticktext = paste0("$", format(LOG_PRICE_TICKS, big.mark = ",", trim = TRUE)),
       title = list(text = if (is.null(title)) "" else title))
}

# -- Leaflet helpers ------------------------------------------------------------

ESRI_DARK <- "https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}"

#' Add key-free basemaps. With `all = TRUE`, adds switchable groups.
add_basemaps <- function(m, all = FALSE) {
  m <- m |> leaflet::addProviderTiles("Esri.WorldGrayCanvas", group = "Light")
  if (!all) return(m)
  m |>
    leaflet::addProviderTiles("OpenStreetMap", group = "Streets") |>
    leaflet::addProviderTiles("Esri.WorldImagery", group = "Satellite") |>
    leaflet::addTiles(ESRI_DARK, group = "Dark",
                      attribution = "Tiles &copy; Esri &mdash; Esri, HERE, Garmin, OpenStreetMap contributors")
}

#' Run `expr` only after a leaflet output has rendered in the browser.
#'
#' Leaflet proxies sent to a map that has not been drawn yet (because its tab
#' is hidden) are dropped. The map reports its bounds once it is drawn, so we
#' wait for that signal before the first proxy update.
map_ready <- function(input, map_id) {
  ready <- shiny::reactiveVal(FALSE)
  shiny::observeEvent(input[[paste0(map_id, "_bounds")]], ready(TRUE),
                      once = TRUE, ignoreNULL = TRUE)
  ready
}

#' Placeholder shown when filters leave nothing to plot.
empty_plotly <- function(msg = "No listings match the current filters.") {
  plotly::plot_ly() |>
    plotly::layout(
      xaxis = list(visible = FALSE), yaxis = list(visible = FALSE),
      paper_bgcolor = "rgba(0,0,0,0)", plot_bgcolor = "rgba(0,0,0,0)",
      annotations = list(list(text = msg, showarrow = FALSE,
                              font = list(size = 14, color = PAL$muted)))
    ) |>
    plotly::config(displayModeBar = FALSE)
}

# -- DT helper ------------------------------------------------------------------

dt_table <- function(df, page_length = 10, escape = TRUE, ...) {
  DT::datatable(
    df,
    rownames = FALSE,
    class = "compact hover",
    escape = escape,
    options = list(pageLength = page_length, scrollX = TRUE, dom = "frtip",
                   language = list(search = "", searchPlaceholder = "Search table...")),
    ...
  )
}

#' The campus reference point, drawn the same way on every map: a white dot
#' with an ink ring and a small text label.
add_ucla_marker <- function(m, group = NULL, label = TRUE,
                            popup = "<b>UCLA</b><br>Every distance in this app is measured from here.") {
  m <- leaflet::addCircleMarkers(m, lng = UCLA_LON, lat = UCLA_LAT, group = group,
                                 radius = 5, color = PAL$ink, weight = 2, opacity = 1,
                                 fillColor = "#FFFFFF", fillOpacity = 1, popup = popup)
  if (label)
    m <- leaflet::addLabelOnlyMarkers(m, lng = UCLA_LON, lat = UCLA_LAT, group = group,
                                      label = "UCLA",
                                      labelOptions = leaflet::labelOptions(
                                        noHide = TRUE, direction = "right", offset = c(10, 0),
                                        textOnly = TRUE, className = "ucla-label"))
  m
}
