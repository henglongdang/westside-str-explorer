# =============================================================================
#  Westside STR Explorer: data preparation pipeline
# -----------------------------------------------------------------------------
#  Turns the raw Inside Airbnb Los Angeles snapshot into the small, tidy files
#  the Shiny app reads at startup.
#
#  Input  (data-raw/):
#    listings.csv.gz          Inside Airbnb "detailed listings" file (LA, 2026-09-14)
#    neighbourhoods.geojson   Inside Airbnb neighborhood boundaries (LA County)
#
#  Output (app/data/):
#    listings_clean.csv               one row per listing, study area only
#    westside_neighborhoods.geojson  boundaries for the study-area neighborhoods
#    metadata.json                    snapshot date, row counts, trimming limits
#
#  Run from the project root:
#    Rscript data-raw/prepare_data.R
#
#  Steps are documented in docs/METHODOLOGY.md. Column definitions are in
#  docs/DATA_DICTIONARY.md.
#
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

suppressPackageStartupMessages({
  library(sf)
  library(jsonlite)
})

source("app/R/utils.R")     # haversine_km(), travel-time helpers
source("app/R/config.R")    # UCLA coordinates, neighborhood lists

# -- 0. Paths and source -------------------------------------------------------

raw_listings_path <- "data-raw/listings.csv.gz"
raw_geo_path      <- "data-raw/neighbourhoods.geojson"
out_dir           <- "app/data"

source_url    <- "https://data.insideairbnb.com/united-states/ca/los-angeles/2026-09-14/data/listings.csv.gz"
snapshot_date <- "2026-09-14"

if (!file.exists(raw_listings_path)) {
  message("Raw listings not found, downloading from Inside Airbnb ...")
  download.file(source_url, raw_listings_path, mode = "wb")
}

dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# -- 1. Import -----------------------------------------------------------------

raw <- read.csv(gzfile(raw_listings_path), stringsAsFactors = FALSE,
                na.strings = c("", "NA", "N/A"),
                colClasses = c(id = "character", host_id = "character"))
message(sprintf("Raw file: %s rows x %s columns", nrow(raw), ncol(raw)))

# -- 2. Select the fields the app uses -----------------------------------------
# Host names, photos, free-text descriptions and other personal fields are
# left out on purpose: the app does not need them.

needed <- c(
  "id", "listing_url", "name", "neighbourhood_cleansed",
  "latitude", "longitude", "property_type", "room_type",
  "accommodates", "bathrooms", "bathrooms_text", "bedrooms", "beds",
  "price", "minimum_nights", "availability_30", "availability_365",
  "number_of_reviews", "number_of_reviews_ltm", "reviews_per_month",
  "last_review", "review_scores_rating", "review_scores_location",
  "review_scores_value", "host_id", "host_since", "host_is_superhost",
  "calculated_host_listings_count", "instant_bookable", "license",
  "estimated_occupancy_l365d", "estimated_revenue_l365d"
)

missing_cols <- setdiff(needed, names(raw))
if (length(missing_cols) > 0) {
  stop("Columns not found in the raw file: ", paste(missing_cols, collapse = ", "))
}

listings <- raw[, needed]
names(listings)[names(listings) == "neighbourhood_cleansed"] <- "neighborhood"

# -- 3. Restrict to the study area ---------------------------------------------

missing_areas <- setdiff(ALL_HOODS, unique(listings$neighborhood))
if (length(missing_areas) > 0) {
  stop("Neighborhoods not found in the raw file: ", paste(missing_areas, collapse = ", "))
}
listings <- listings[listings$neighborhood %in% ALL_HOODS, ]
n_study_area <- nrow(listings)

# -- 4. Parse types ------------------------------------------------------------

to_num <- function(x) suppressWarnings(as.numeric(gsub("[$,]", "", x)))
to_lgl <- function(x) ifelse(is.na(x), NA, x == "t")

listings$price <- to_num(listings$price)

# Bathrooms: use the numeric column when present, otherwise parse the text
# ("1.5 shared baths" -> 1.5, "Half-bath" -> 0.5).
bath_txt <- tolower(listings$bathrooms_text)
bath_num <- to_num(sub("^([0-9.]+).*$", "\\1", bath_txt))
bath_num[is.na(bath_num) & grepl("half", bath_txt)] <- 0.5
listings$bathrooms <- ifelse(is.na(listings$bathrooms), bath_num, listings$bathrooms)
listings$bath_shared <- grepl("shared", bath_txt)
listings$bathrooms_text <- NULL

listings$host_is_superhost <- to_lgl(listings$host_is_superhost)
listings$instant_bookable  <- to_lgl(listings$instant_bookable)
listings$host_since        <- as.Date(listings$host_since)
listings$last_review       <- as.Date(listings$last_review)

# -- 5. Remove incomplete, impossible and duplicate rows -----------------------
# Only the fields every chart relies on have to be present. Review scores,
# bedrooms and the like may be missing and are kept as NA.

core_fields <- c("id", "latitude", "longitude", "room_type", "accommodates",
                 "price", "availability_365", "host_id",
                 "calculated_host_listings_count")

listings <- listings[complete.cases(listings[, core_fields]), ]
n_after_na <- nrow(listings)

listings <- listings[listings$price > 0 & listings$accommodates > 0, ]
listings <- listings[!duplicated(listings$id), ]

# -- 6. Trim price outliers (1st and 99th percentile) --------------------------

price_limits <- unname(quantile(listings$price, c(0.01, 0.99)))
listings <- listings[listings$price >= price_limits[1] &
                     listings$price <= price_limits[2], ]

# -- 7. Derived fields ---------------------------------------------------------

listings$region <- ifelse(listings$neighborhood %in% CORE_HOODS,
                          "Core (UCLA-adjacent)", "Greater Westside")

listings$dist_ucla_km <- haversine_km(listings$latitude, listings$longitude,
                                      UCLA_LAT, UCLA_LON)
listings$walk_min     <- round(travel_minutes(listings$dist_ucla_km, "walk"))
listings$bike_min     <- round(travel_minutes(listings$dist_ucla_km, "bike"))
listings$distance_band <- distance_band(listings$dist_ucla_km)

listings$price_per_guest <- listings$price / listings$accommodates

listings$stay_type <- ifelse(!is.na(listings$minimum_nights) &
                             listings$minimum_nights >= 30,
                             "30+ nights (mid/long stay)",
                             "Under 30 nights (short stay)")

listings$host_type <- cut(listings$calculated_host_listings_count,
                          breaks = c(0, 1, 5, 20, Inf),
                          labels = c("Single listing", "2-5 listings",
                                     "6-20 listings", "21+ listings"))

lic <- tolower(ifelse(is.na(listings$license), "", listings$license))
listings$license_status <- ifelse(lic == "", "None shown",
                           ifelse(grepl("exempt", lic), "Exempt",
                           ifelse(grepl("pending", lic), "Pending",
                                  "Registration number shown")))
listings$license <- NULL

# Tidy numerics so the CSV stays small.
listings$latitude     <- round(listings$latitude, 5)
listings$longitude    <- round(listings$longitude, 5)
listings$dist_ucla_km <- round(listings$dist_ucla_km, 3)
listings$price_per_guest <- round(listings$price_per_guest, 2)

listings <- listings[order(listings$neighborhood, listings$price), ]
rownames(listings) <- NULL

# -- 8. Sanity checks ----------------------------------------------------------

stopifnot(
  all(listings$price > 0),
  all(listings$dist_ucla_km < 30),
  !anyDuplicated(listings$id),
  all(listings$neighborhood %in% ALL_HOODS)
)

print(table(listings$region))
print(sort(table(listings$neighborhood), decreasing = TRUE))
print(summary(listings[, c("price", "dist_ucla_km", "availability_365")]))

# -- 9. Write outputs ----------------------------------------------------------

write.csv(listings, file.path(out_dir, "listings_clean.csv"), row.names = FALSE)

geo <- st_read(raw_geo_path, quiet = TRUE)
names(geo)[names(geo) == "neighbourhood"] <- "neighborhood"   # Inside Airbnb spelling
geo <- geo[geo$neighborhood %in% ALL_HOODS, c("neighborhood", "geometry")]
geo$region <- ifelse(geo$neighborhood %in% CORE_HOODS,
                     "Core (UCLA-adjacent)", "Greater Westside")
geo <- st_make_valid(geo)
geo_out <- file.path(out_dir, "westside_neighborhoods.geojson")
if (file.exists(geo_out)) file.remove(geo_out)
st_write(geo, geo_out, quiet = TRUE)

metadata <- list(
  source          = "Inside Airbnb, Los Angeles detailed listings",
  source_url      = source_url,
  snapshot_date   = snapshot_date,
  prepared_on     = as.character(Sys.Date()),
  rows_raw        = nrow(raw),
  rows_study_area = n_study_area,
  rows_after_na   = n_after_na,
  rows_final      = nrow(listings),
  price_trim_low  = round(price_limits[1], 2),
  price_trim_high = round(price_limits[2], 2),
  ucla_lat        = UCLA_LAT,
  ucla_lon        = UCLA_LON,
  core_hoods      = CORE_HOODS,
  westside_hoods  = WESTSIDE_HOODS
)
write_json(metadata, file.path(out_dir, "metadata.json"),
           auto_unbox = TRUE, pretty = TRUE)

message(sprintf("Done: %s listings written to %s", nrow(listings), out_dir))
