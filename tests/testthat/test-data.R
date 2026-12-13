test_that("prepared listings meet the data contract", {
  skip_if_not(file.exists(listings_path), "Run data-raw/prepare_data.R first")
  df <- load_listings(listings_path)

  required <- c("id", "listing_url", "neighborhood", "latitude", "longitude",
                "room_type", "accommodates", "price", "availability_365",
                "host_id", "calculated_host_listings_count", "dist_ucla_km",
                "region", "distance_band", "stay_type", "host_type",
                "license_status", "walk_min", "bike_min")
  expect_true(all(required %in% names(df)))

  expect_false(anyDuplicated(df$id) > 0)
  expect_true(all(df$neighborhood %in% ALL_HOODS))
  expect_true(all(df$price > 0))
  expect_true(all(df$accommodates > 0))
  expect_true(all(df$availability_365 >= 0 & df$availability_365 <= 365))
  expect_true(all(df$dist_ucla_km >= 0 & df$dist_ucla_km < 30))
  expect_true(all(is.na(df$review_scores_rating) |
                  (df$review_scores_rating >= 0 & df$review_scores_rating <= 5)))
  # IDs must keep every digit (no float rounding)
  expect_true(all(grepl("^[0-9]+$", df$id)))
  expect_true(all(mapply(function(i, u) grepl(i, u, fixed = TRUE), df$id, df$listing_url)))
  # Distances agree with coordinates
  expect_equal(df$dist_ucla_km,
               haversine_km(df$latitude, df$longitude, UCLA_LAT, UCLA_LON),
               tolerance = 1e-3)
})

test_that("metadata and boundaries are consistent with listings", {
  skip_if_not(file.exists(meta_path))
  meta <- load_metadata(meta_path)
  df <- load_listings(listings_path)
  expect_equal(meta$rows_final, nrow(df))
  expect_true(all(df$price >= meta$price_trim_low & df$price <= meta$price_trim_high))
  geo <- load_geo(geo_path)
  expect_setequal(geo$neighborhood, ALL_HOODS)
})

test_that("models fit and give sensible output", {
  skip_if_not(file.exists(listings_path))
  df <- load_listings(listings_path)
  est <- fit_estimator(df)
  expect_gt(est$r2, 0.5)
  nd <- data.frame(room_type = factor("Entire home/apt", levels = est$rooms),
                   neighborhood = factor("Westwood", levels = est$hoods),
                   guests_c = 2, bedrooms_c = 1, bathrooms_c = 1, bath_shared = FALSE,
                   dist_ucla_km = 1, monthly = FALSE)
  p <- exp(predict(est$model, nd))
  expect_gt(p, 50); expect_lt(p, 1000)

  m <- fit_price_model(df, "log")
  expect_s3_class(m, "lm")
  expect_null(fit_price_model(df[1:5, ], "log"))

  s <- hood_summary(df)
  expect_equal(sum(s$listings), nrow(df))
})
