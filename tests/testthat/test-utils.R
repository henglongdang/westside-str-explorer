test_that("haversine_km matches known distances", {
  # Zero distance
  expect_equal(haversine_km(34, -118, 34, -118), 0)
  # UCLA to Santa Monica Pier is about 8 km
  d <- haversine_km(UCLA_LAT, UCLA_LON, 34.0100, -118.4962)
  expect_gt(d, 7.5); expect_lt(d, 8.5)
  # One degree of latitude is about 111.2 km
  expect_equal(haversine_km(0, 0, 1, 0), 111.19, tolerance = 0.01)
  # Symmetric and vectorized
  expect_equal(haversine_km(34, -118, 35, -117), haversine_km(35, -117, 34, -118))
  expect_length(haversine_km(c(34, 35), c(-118, -118), UCLA_LAT, UCLA_LON), 2)
})

test_that("travel_minutes applies detour factor and speeds", {
  expect_equal(travel_minutes(5, "walk"), 5 * 1.3 / 5 * 60)
  expect_equal(travel_minutes(15, "bike"), 15 * 1.3 / 15 * 60)
  expect_error(travel_minutes(1, "fly"))
})

test_that("distance_band buckets correctly", {
  b <- distance_band(c(0.2, 1, 2.9, 3, 7, 12))
  expect_equal(as.character(b),
               c("Under 1 km", "1-3 km", "1-3 km", "3-5 km", "5-10 km", "Over 10 km"))
  expect_equal(levels(b), BAND_LEVELS)
})

test_that("formatters handle values and NA", {
  expect_equal(fmt_dollar(1234.4), "$1,234")
  expect_equal(fmt_dollar(NA), "-")
  expect_equal(fmt_pct(0.256), "26%")
  expect_equal(fmt_minutes(45), "45 min")
  expect_equal(fmt_minutes(75), "1 h 15 min")
  expect_equal(fmt_p(0.0001), "p < 0.001")
  expect_equal(html_escape("<b>&\"</b>"), "&lt;b&gt;&amp;&quot;&lt;/b&gt;")
})

test_that("value_score is bounded and rewards cheap, close, well-rated listings", {
  s <- value_score(price_per_guest = c(50, 200), room_type = c("A", "A"),
                   dist_km = c(1, 10), rating = c(5, 4))
  expect_true(all(s >= 0 & s <= 100))
  expect_gt(s[1], s[2])
})

test_that("gini is 0 for equal and near 1 for concentrated counts", {
  expect_equal(gini(rep(1, 10)), 0)
  expect_gt(gini(c(rep(1, 99), 1000)), 0.8)
})
