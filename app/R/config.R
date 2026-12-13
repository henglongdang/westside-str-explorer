# =============================================================================
#  config.R: constants shared by the app and the data pipeline
#  Copyright (c) 2026 Henglong Dang. All rights reserved. See LICENSE.
# =============================================================================

APP_TITLE    <- "Westside STR Explorer"
APP_SUBTITLE <- "Short-term rentals around UCLA"
APP_VERSION  <- "2.1.0"
DOCS_URL     <- "https://henglongdang.github.io/westside-str-explorer/"
REPO_URL     <- "https://github.com/henglongdang/westside-str-explorer"
APP_AUTHOR   <- "Henglong Dang"

# Reference point for every distance in the app (central UCLA campus).
UCLA_LAT <- 34.0689
UCLA_LON <- -118.4452

# The five neighborhoods that border campus, plus a ring of nearby Westside
# neighborhoods for context. Names match Inside Airbnb's
# `neighborhood_cleansed` field exactly.
CORE_HOODS <- c("Westwood", "Brentwood", "Sawtelle", "Palms", "Santa Monica")

WESTSIDE_HOODS <- c("Bel-Air", "Beverly Hills", "Century City",
                    "West Los Angeles", "Rancho Park", "Cheviot Hills",
                    "Beverlywood", "Mar Vista", "Culver City", "Venice",
                    "Del Rey", "Pacific Palisades")

ALL_HOODS <- c(CORE_HOODS, WESTSIDE_HOODS)

REGIONS <- c("Core (UCLA-adjacent)", "Greater Westside")

# Distance rings drawn on the map (km).
DISTANCE_RINGS_KM <- c(1, 3, 5, 10)

# Travel-speed assumptions used for rough commute estimates.
# A 1.3 detour factor converts straight-line distance to street distance.
DETOUR_FACTOR <- 1.3
SPEED_KMH     <- c(walk = 5, bike = 15, drive = 25)

# -- Palette ------------------------------------------------------------------
# Muted, map-derived colors: Pacific slate as the single data anchor, with
# eucalyptus, stucco and jacaranda as supporting categorical tones.
PAL <- list(
  ink      = "#1C2321",   # body text
  muted    = "#5E6763",   # secondary text
  paper    = "#F2F3F1",   # page background
  card     = "#FFFFFF",   # panels
  line     = "#DCDFDB",   # rules and borders
  accent   = "#2E4A62",   # Pacific slate: primary data color, core areas
  accent2  = "#7C9A86",   # eucalyptus
  accent3  = "#C8B58A",   # stucco
  accent4  = "#A3ADA8",   # neutral sage-gray: secondary / comparison
  accent5  = "#8E7BA6"    # jacaranda
)

# Sequential ramp, light stucco to deep slate (used for price, density, choropleths).
SEQ_RAMP <- c("#E6DFC9", "#C9C7A9", "#9FAE98", "#73938F", "#4F7383", "#2E4A62", "#1B2D3D")

ROOM_COLORS <- c(
  "Entire home/apt" = "#2E4A62",
  "Private room"    = "#7C9A86",
  "Hotel room"      = "#C8B58A",
  "Shared room"     = "#8E7BA6"
)

REGION_COLORS <- c(
  "Core (UCLA-adjacent)" = "#2E4A62",
  "Greater Westside"     = "#A3ADA8"
)

BAND_LEVELS <- c("Under 1 km", "1-3 km", "3-5 km", "5-10 km", "Over 10 km")
