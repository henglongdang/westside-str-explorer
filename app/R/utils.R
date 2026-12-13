# =============================================================================
#  utils.R: pure helper functions (no Shiny); used by the app, the data
#  pipeline and the tests
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

#' Great-circle distance between two points, in kilometers.
#'
#' Haversine formula on a sphere with radius 6,371 km. Vectorised over every
#' argument. See https://en.wikipedia.org/wiki/Haversine_formula
#'
#' @param lat1,lon1 Latitude and longitude of the first point(s), in degrees.
#' @param lat2,lon2 Latitude and longitude of the second point(s), in degrees.
#' @return Numeric vector of distances in km.
haversine_km <- function(lat1, lon1, lat2, lon2) {
  earth_radius <- 6371
  to_rad <- pi / 180
  dlat <- (lat2 - lat1) * to_rad
  dlon <- (lon2 - lon1) * to_rad
  a <- sin(dlat / 2)^2 +
       cos(lat1 * to_rad) * cos(lat2 * to_rad) * sin(dlon / 2)^2
  2 * earth_radius * asin(pmin(1, sqrt(a)))
}

#' Rough travel time for a straight-line distance.
#'
#' Multiplies by DETOUR_FACTOR to approximate street distance, then divides
#' by the mode's speed in SPEED_KMH. These are planning estimates, not routing.
#'
#' @param km   Straight-line distance(s) in km.
#' @param mode One of "walk", "bike", "drive".
#' @return Minutes (numeric).
travel_minutes <- function(km, mode = c("walk", "bike", "drive")) {
  mode <- match.arg(mode)
  km * DETOUR_FACTOR / SPEED_KMH[[mode]] * 60
}

#' Bucket distances into the bands used throughout the app.
distance_band <- function(km) {
  factor(
    cut(km, breaks = c(-Inf, 1, 3, 5, 10, Inf), labels = BAND_LEVELS,
        right = FALSE),
    levels = BAND_LEVELS
  )
}

# -- Formatting ---------------------------------------------------------------

fmt_dollar <- function(x, digits = 0) {
  ifelse(is.na(x), "-",
         paste0("$", formatC(x, format = "f", digits = digits, big.mark = ",")))
}

fmt_num <- function(x, digits = 0) {
  ifelse(is.na(x), "-", formatC(x, format = "f", digits = digits, big.mark = ","))
}

fmt_pct <- function(x, digits = 0) {
  ifelse(is.na(x), "-", paste0(formatC(100 * x, format = "f", digits = digits), "%"))
}

fmt_p <- function(p) {
  if (is.na(p)) return("-")
  if (p < 0.001) "p < 0.001" else paste0("p = ", formatC(p, format = "f", digits = 3))
}

#' Minutes as "12 min" or "1 h 05 min".
fmt_minutes <- function(m) {
  m <- round(m)
  ifelse(m < 60, paste0(m, " min"),
         sprintf("%d h %02d min", m %/% 60, m %% 60))
}

#' Escape text for safe insertion into HTML popups.
html_escape <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  gsub("\"", "&quot;", x, fixed = TRUE)
}

#' Simple "value score": how cheap a listing is per guest relative to listings
#' of the same room type, blended with proximity and guest rating.
#' Returns 0-100, higher is better value. Used to rank Rental Finder results.
value_score <- function(price_per_guest, room_type, dist_km, rating) {
  # Price component: percentile rank within room type (cheaper = higher)
  price_rank <- ave(price_per_guest, room_type,
                    FUN = function(v) 1 - (rank(v, ties.method = "average") - 1) /
                                          max(1, length(v) - 1))
  dist_score <- pmax(0, 1 - dist_km / 15)
  rating_score <- ifelse(is.na(rating), 0.5, pmax(0, (rating - 3.5) / 1.5))
  round(100 * (0.5 * price_rank + 0.3 * dist_score + 0.2 * rating_score))
}

#' Format a date the US way, e.g. "September 14, 2026".
fmt_date_us <- function(x) {
  d <- as.Date(x)
  sprintf("%s %d, %s", format(d, "%B"), as.integer(format(d, "%d")), format(d, "%Y"))
}
