# =============================================================================
#  Deploy Westside STR Explorer to shinyapps.io
# -----------------------------------------------------------------------------
#  One-time setup (run once per computer, in the R console):
#    1. install.packages("rsconnect")
#    2. Log in at https://www.shinyapps.io  ->  Account  ->  Tokens  ->  Show
#    3. Copy the rsconnect::setAccountInfo(name = ..., token = ..., secret = ...)
#       line it shows you and run it in the R console. Do not save the token
#       in this file or commit it anywhere.
#
#  Deploy (from the project root, i.e. the folder containing app/):
#    source("deploy/deploy.R")
#
#  Full instructions: docs/DEPLOYMENT.md
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

APP_DIR   <- "app"
APP_NAME  <- "westside-str-explorer"      # becomes https://<account>.shinyapps.io/westside-str-explorer/
APP_TITLE <- "Westside STR Explorer"
ACCOUNT   <- NULL                         # set to your shinyapps.io account name if you have several

if (!requireNamespace("rsconnect", quietly = TRUE)) {
  stop("Install rsconnect first: install.packages(\"rsconnect\")", call. = FALSE)
}
if (!dir.exists(APP_DIR)) {
  stop("Run this script from the project root (the folder that contains app/).", call. = FALSE)
}

accts <- rsconnect::accounts()
if (is.null(accts) || nrow(accts) == 0) {
  stop(paste(
    "No shinyapps.io account is linked on this computer.",
    "Go to https://www.shinyapps.io -> Account -> Tokens -> Show, copy the",
    "rsconnect::setAccountInfo(...) line and run it in the R console, then",
    "source this script again.", sep = "\n"), call. = FALSE)
}
if (is.null(ACCOUNT)) ACCOUNT <- accts$name[1]

# shinyapps.io builds packages on Ubuntu 22.04 (GDAL 3.4). terra >= 1.9 needs a
# newer GDAL and fails to compile there. leaflet -> raster -> terra pulls it in,
# and rsconnect deploys whatever version is installed locally, so pin 1.8-93.
if (requireNamespace("terra", quietly = TRUE) &&
    utils::packageVersion("terra") >= "1.9") {
  stop(paste0(
    "terra ", utils::packageVersion("terra"), " is installed, but shinyapps.io can only build terra < 1.9.\n",
    "Install the pinned version, then deploy again:\n",
    "  download https://cran.r-project.org/src/contrib/Archive/terra/terra_1.8-93.tar.gz\n",
    "  R CMD INSTALL --no-test-load terra_1.8-93.tar.gz   (needs Rtools)\n",
    "See docs/DEPLOYMENT.md, 'Pinned packages'."), call. = FALSE)
}

# Upload only what the app needs.
app_files <- c(
  "app.R",
  list.files(file.path(APP_DIR, "R"),    full.names = FALSE, recursive = TRUE) |> (\(f) file.path("R", f))(),
  list.files(file.path(APP_DIR, "data"), full.names = FALSE, recursive = TRUE) |> (\(f) file.path("data", f))(),
  list.files(file.path(APP_DIR, "www"),  full.names = FALSE, recursive = TRUE) |> (\(f) file.path("www", f))()
)

message(sprintf("Deploying %d files to %s.shinyapps.io/%s ...", length(app_files), ACCOUNT, APP_NAME))

rsconnect::deployApp(
  appDir         = APP_DIR,
  appFiles       = app_files,
  appName        = APP_NAME,
  appTitle       = APP_TITLE,
  account        = ACCOUNT,
  server         = "shinyapps.io",
  forceUpdate    = TRUE,
  launch.browser = interactive()
)
