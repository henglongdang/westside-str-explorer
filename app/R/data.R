# =============================================================================
#  data.R: load the prepared data once at startup
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

load_listings <- function(path = "data/listings_clean.csv") {
  df <- read.csv(path, stringsAsFactors = FALSE,
                 colClasses = c(id = "character", host_id = "character"))
  df$room_type     <- factor(df$room_type, levels = names(ROOM_COLORS))
  df$region        <- factor(df$region, levels = REGIONS)
  df$distance_band <- factor(df$distance_band, levels = BAND_LEVELS)
  df$host_type     <- factor(df$host_type,
                             levels = c("Single listing", "2-5 listings",
                                        "6-20 listings", "21+ listings"))
  df$neighborhood <- factor(df$neighborhood, levels = ALL_HOODS)
  df$last_review   <- as.Date(df$last_review)
  df$host_since    <- as.Date(df$host_since)
  df
}

load_geo <- function(path = "data/westside_neighborhoods.geojson") {
  sf::st_read(path, quiet = TRUE)
}

load_metadata <- function(path = "data/metadata.json") {
  jsonlite::read_json(path, simplifyVector = TRUE)
}

#' Data dictionary shown in the app (mirrors docs/DATA_DICTIONARY.md).
data_dictionary <- function() {
  data.frame(
    Field = c("id", "listing_url", "name", "neighborhood", "region",
              "latitude / longitude", "property_type", "room_type",
              "accommodates", "bedrooms / beds / bathrooms", "bath_shared",
              "price", "price_per_guest", "minimum_nights", "stay_type",
              "availability_30 / availability_365", "number_of_reviews",
              "number_of_reviews_ltm", "reviews_per_month", "last_review",
              "review_scores_rating / _location / _value", "host_id",
              "host_since", "host_is_superhost", "calculated_host_listings_count",
              "host_type", "instant_bookable", "license_status",
              "estimated_occupancy_l365d", "estimated_revenue_l365d",
              "dist_ucla_km", "distance_band", "walk_min / bike_min"),
    Type = c("text", "text", "text", "category", "category", "number",
             "category", "category", "integer", "number", "true/false",
             "number (USD)", "number (USD)", "integer", "category", "integer",
             "integer", "integer", "number", "date", "number (0-5)", "text",
             "date", "true/false", "integer", "category", "true/false",
             "category", "integer (nights)", "number (USD)", "number (km)",
             "category", "integer (min)"),
    Source = c(rep("Inside Airbnb", 4), "Derived", rep("Inside Airbnb", 5),
               "Derived", "Inside Airbnb (cleaned)", "Derived", "Inside Airbnb",
               "Derived", rep("Inside Airbnb", 10), "Derived", "Inside Airbnb",
               "Derived", "Inside Airbnb (estimate)", "Inside Airbnb (estimate)",
               "Derived", "Derived", "Derived"),
    Description = c(
      "Airbnb listing identifier (stored as text to keep all digits).",
      "Public Airbnb page for the listing.",
      "Listing title, as written by the host.",
      "Inside Airbnb's cleaned neighborhood name.",
      "Core (the five UCLA-adjacent neighborhoods) or Greater Westside.",
      "Listing location. Airbnb jitters these by up to ~150 m for privacy.",
      "Host-selected property type (e.g. Entire rental unit).",
      "Entire home/apt, Private room, Hotel room or Shared room.",
      "Maximum number of guests.",
      "Counts as listed. Bathrooms are parsed from text where needed.",
      "TRUE when the bathroom is described as shared.",
      "Advertised nightly price in USD, with $ and commas removed.",
      "price divided by accommodates.",
      "Shortest stay the host accepts.",
      "Under 30 nights (short stay) or 30+ nights (mid/long stay).",
      "Nights open on the calendar in the next 30 / 365 days (not bookings).",
      "Total reviews.",
      "Reviews in the last 12 months.",
      "Average reviews per month since the first review.",
      "Date of the most recent review.",
      "Guest review scores. Missing when there are no reviews.",
      "Airbnb host identifier.",
      "Date the host joined Airbnb.",
      "Superhost badge at scrape time.",
      "Number of listings this host has in Los Angeles.",
      "Single, 2-5, 6-20 or 21+ listings for that host.",
      "Whether the listing can be booked without host approval.",
      "Registration number shown, Exempt, Pending, or None shown.",
      "Inside Airbnb's modeled occupied nights over the past year.",
      "Inside Airbnb's modeled revenue over the past year (price x occupancy).",
      "Straight-line (haversine) distance to central UCLA.",
      "Under 1, 1-3, 3-5, 5-10 or over 10 km.",
      "Rough walk (5 km/h) and bike (15 km/h) time with a 1.3 detour factor."
    ),
    stringsAsFactors = FALSE
  )
}
