# Load the app's helper code and data for testing.
# Tests run from tests/testthat/, so paths are relative to the project root.
root <- normalizePath(file.path("..", ".."))
app_dir <- file.path(root, "app")
for (f in list.files(file.path(app_dir, "R"), pattern = "\\.R$", full.names = TRUE)) {
  source(f, local = FALSE)
}
listings_path <- file.path(app_dir, "data", "listings_clean.csv")
geo_path      <- file.path(app_dir, "data", "westside_neighborhoods.geojson")
meta_path     <- file.path(app_dir, "data", "metadata.json")
